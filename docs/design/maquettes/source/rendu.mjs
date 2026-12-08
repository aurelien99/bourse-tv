// Rendu des maquettes en PNG avec Chrome sans interface, piloté par le protocole DevTools.
// Aucune dépendance npm : Node 22 (fetch et WebSocket intégrés) et un Chrome installé.
// Usage : node docs/design/maquettes/source/rendu.mjs [chemin-de-chrome]
// Chaque page doit porter la mention de maquette, sinon le rendu s’arrête. TEXTES=fichier.json garde le texte de chaque page.
import { spawn } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const ici = dirname(fileURLToPath(import.meta.url));
const sortie = resolve(ici, "..");
const chrome = process.argv[2] || process.env.CHROME || "google-chrome";
const port = 9333;
const FILIGRANE = "Maquette · données d’exemple · pas une capture";
const textes = {};

// largeur et hauteur en points CSS, échelle = densité (2 pour @2x).
export const TRAVAUX = [
  ["accueil.html", "maquette-accueil.png", 1920, 1080, 1],
  ["accueil.html?palette=bleu-orange", "maquette-accueil-bleu-orange.png", 1920, 1080, 1],
  ["fiche.html?lang=fr", "maquette-fiche-fr.png", 1920, 1080, 1],
  ["fiche.html?lang=fr&valeur=mc", "maquette-fiche-fr-cloture.png", 1920, 1080, 1],
  ["fiche.html?lang=de&focus=courbe", "maquette-fiche-de.png", 1920, 1080, 1],
  ["fiche.html?lang=ja", "maquette-fiche-ja.png", 1920, 1080, 1],
  ["galerie.html", "maquette-galerie.png", 1920, 1080, 1],
  ["top-shelf.html", "maquette-top-shelf.png", 1920, 1080, 1],
  ["tuile.html?forme=16-9", "maquette-top-shelf-16-9.png", 908, 512, 2],
  ["tuile.html?forme=carre", "maquette-top-shelf-carre.png", 608, 608, 2],
  ["tuile.html?forme=affiche", "maquette-top-shelf-affiche.png", 404, 608, 2],
  ["tuile.html?forme=16-9&prix=1", "maquette-top-shelf-16-9-avec-prix.png", 908, 512, 2],
  ["tuile.html?forme=carre&prix=1", "maquette-top-shelf-carre-avec-prix.png", 608, 608, 2],
  ["tuile.html?forme=affiche&prix=1", "maquette-top-shelf-affiche-avec-prix.png", 404, 608, 2],
  ["statique.html", "maquette-top-shelf-statique-1x.png", 2320, 720, 1],
  ["statique.html", "maquette-top-shelf-statique-2x.png", 2320, 720, 2],
  ["constellation.html", "maquette-constellation.png", 1920, 1080, 1],
  ["match.html", "maquette-match.png", 1920, 1080, 1],
];

const attendre = (ms) => new Promise((r) => setTimeout(r, ms));

async function adresseDebogage() {
  for (let i = 0; i < 100; i++) {
    try {
      const r = await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, { method: "PUT" });
      if (r.ok) return (await r.json()).webSocketDebuggerUrl;
    } catch {}
    await attendre(100);
  }
  throw new Error("Chrome ne répond pas sur le port de débogage.");
}

function client(url) {
  const ws = new WebSocket(url);
  let id = 0;
  const attente = new Map();
  const ecouteurs = [];
  ws.onmessage = (e) => {
    const m = JSON.parse(e.data);
    if (m.id && attente.has(m.id)) {
      const { ok, ko } = attente.get(m.id);
      attente.delete(m.id);
      m.error ? ko(new Error(m.error.message)) : ok(m.result);
    } else if (m.method) {
      ecouteurs.filter((l) => l.methode === m.method).forEach((l) => l.f(m.params));
    }
  };
  const ouvert = new Promise((r) => (ws.onopen = r));
  return {
    ouvert,
    envoyer(methode, params = {}) {
      return new Promise((ok, ko) => {
        attente.set(++id, { ok, ko });
        ws.send(JSON.stringify({ id, method: methode, params }));
      });
    },
    une(methode) {
      return new Promise((r) => {
        const l = { methode, f: (p) => { ecouteurs.splice(ecouteurs.indexOf(l), 1); r(p); } };
        ecouteurs.push(l);
      });
    },
    fermer: () => ws.close(),
  };
}

const profil = mkdtempSync(join(tmpdir(), "bourse-maquettes-"));
const navigateur = spawn(chrome, [
  "--headless=new",
  `--remote-debugging-port=${port}`,
  `--user-data-dir=${profil}`,
  "--no-first-run",
  "--no-default-browser-check",
  "--no-sandbox",
  "--disable-gpu",
  "--hide-scrollbars",
  "--force-color-profile=srgb",
  "about:blank",
], { stdio: "ignore" });

try {
  const cdp = client(await adresseDebogage());
  await cdp.ouvert;
  await cdp.envoyer("Page.enable");
  const filtre = process.env.FILTRE;
  for (const [page, fichier, l, h, echelle] of TRAVAUX) {
    if (filtre && !fichier.includes(filtre)) continue;
    await cdp.envoyer("Emulation.setDeviceMetricsOverride", { width: l, height: h, deviceScaleFactor: echelle, mobile: false });
    const charge = cdp.une("Page.loadEventFired");
    const [chemin, requete] = page.split("?");
    const url = pathToFileURL(join(ici, chemin)).href + (requete ? `?${requete}` : "");
    await cdp.envoyer("Page.navigate", { url });
    await charge;
    await cdp.envoyer("Runtime.evaluate", { expression: "document.fonts.ready.then(() => true)", awaitPromise: true });
    await attendre(250);
    const { result } = await cdp.envoyer("Runtime.evaluate", {
      expression: "JSON.stringify({ f: document.querySelector('.filigrane')?.textContent ?? null, t: document.body.innerText })",
      returnByValue: true,
    });
    const { f, t } = JSON.parse(result.value);
    if (f !== FILIGRANE) throw new Error(`${fichier} : mention « ${FILIGRANE} » absente`);
    textes[fichier] = t;
    const { data } = await cdp.envoyer("Page.captureScreenshot", { format: "png", fromSurface: true });
    writeFileSync(join(sortie, fichier), Buffer.from(data, "base64"));
    console.log(`${fichier}  ${l * echelle}×${h * echelle}  mention OK`);
  }
  cdp.fermer();
  if (process.env.TEXTES) writeFileSync(process.env.TEXTES, JSON.stringify(textes, null, 2));
} finally {
  navigateur.kill("SIGKILL");
  await attendre(300);
  rmSync(profil, { recursive: true, force: true });
}
