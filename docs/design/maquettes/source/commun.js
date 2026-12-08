// Utilitaires partagés des maquettes. Aucune donnée réelle : tous les cours sont des exemples.
const NB = String.fromCharCode(160);
const P = new URLSearchParams(location.search);
const LANG = P.get("lang") || "fr";
const PALETTE = P.get("palette") || "vert-rouge";
const REDUIT = P.get("reduit") === "1";
document.body.dataset.palette = PALETTE;

const SEPARATEURS = { fr: [NB, ","], de: [".", ","], en: [",", "."], ja: [",", "."] };

// Même règle que Numerals.number : groupe dès 4 chiffres, signe moins ASCII.
function nombre(v, dec = 2, lang = LANG) {
  const [g, d] = SEPARATEURS[lang];
  const [ent, frac] = Math.abs(v).toFixed(dec).split(".");
  const groupe = ent.replace(/\B(?=(\d{3})+(?!\d))/g, g);
  return (v < 0 ? "-" : "") + groupe + (frac ? d + frac : "");
}

// Même règle que Numerals.percent : deux décimales, + pour une hausse, insécable si la virgule est décimale.
function pourcent(v, lang = LANG) {
  const corps = (v > 0 ? "+" : "") + nombre(v, 2, lang);
  return corps + (SEPARATEURS[lang][1] === "," ? NB : "") + "%";
}

const SYMBOLES = {
  fr: { EUR: ["€", true], USD: ["$US", true] },
  de: { EUR: ["€", true], USD: ["$", true] },
  en: { EUR: ["€", false], USD: ["$", false] },
  ja: { EUR: ["€", false], USD: ["$", false] },
};

// Date du jour de la scène, telle que le formateur de l’app doit la produire (gabarit « EEE d MMM », sans majuscule forcée).
// En code, la date passe par MarketFormat, jamais par une chaîne écrite en dur.
const JOUR = { fr: "mar. 1 déc.", de: "Di., 1. Dez.", en: "Tue, Dec 1", ja: "12月1日(火)" };

function prix(v, devise, lang = LANG) {
  const corps = nombre(v, 2, lang);
  if (!devise) return corps;
  const [s, suffixe] = SYMBOLES[lang][devise];
  return suffixe ? corps + NB + s : s + corps;
}

function sens(v) {
  return v > 0 ? "hausse" : v < 0 ? "baisse" : "neutre";
}

function fleche(v, taille = 24, couleur = "currentColor", epaisseur = 3) {
  const t = taille;
  if (v === 0) {
    return `<svg width="${t}" height="${t}" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 9h14M5 15h14" stroke="${couleur}" stroke-width="${epaisseur}" stroke-linecap="round"/></svg>`;
  }
  const d = v > 0 ? "M12 20V4M5 11l7-7 7 7" : "M12 4v16M5 13l7 7 7-7";
  return `<svg width="${t}" height="${t}" viewBox="0 0 24 24" aria-hidden="true"><path d="${d}" fill="none" stroke="${couleur}" stroke-width="${epaisseur}" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
}

function pastille(v, taille = 24, lang = LANG) {
  return `<span class="pastille ${sens(v)}" style="font-size:${taille}px">${fleche(v, Math.round(taille * 0.92), "#fff", 3)}${pourcent(v, lang)}</span>`;
}

// Pictogrammes provisoires dessinés pour la maquette. L’app garde ses SF Symbols.
const PICTO = {
  accueil: `<svg width="30" height="30" viewBox="0 0 24 24"><path d="M3 11.5 12 4l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z" fill="currentColor"/></svg>`,
  spectacle: `<svg width="32" height="30" viewBox="0 0 26 24"><rect x="2" y="5" width="22" height="14" rx="2.5" fill="none" stroke="currentColor" stroke-width="2.2"/><path d="M9 22h8" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/><path d="M13 8.2l1.1 2.5 2.6.3-2 1.8.6 2.6-2.3-1.4-2.3 1.4.6-2.6-2-1.8 2.6-.3z" fill="currentColor"/></svg>`,
  info: `<svg width="30" height="30" viewBox="0 0 24 24"><circle cx="12" cy="12" r="9.5" fill="none" stroke="currentColor" stroke-width="2.2"/><path d="M12 10.5v6.5" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/><circle cx="12" cy="7.3" r="1.5" fill="currentColor"/></svg>`,
  reglages: `<svg width="30" height="30" viewBox="0 0 24 24"><circle cx="12" cy="12" r="3.4" fill="none" stroke="currentColor" stroke-width="2.2"/><path d="M12 2.8v3M12 18.2v3M2.8 12h3M18.2 12h3M5.5 5.5l2.1 2.1M16.4 16.4l2.1 2.1M5.5 18.5l2.1-2.1M16.4 7.6l2.1-2.1" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/></svg>`,
};

function bouton(libelle, picto, classes = "") {
  return `<span class="verre ${classes}">${picto ? PICTO[picto] : ""}<span>${libelle}</span></span>`;
}

function filigrane() {
  const f = document.createElement("div");
  f.className = "filigrane";
  f.textContent = "Maquette · données d’exemple · pas une capture";
  document.querySelector(".ecran").appendChild(f);
}

function noteMaquette(texte, style) {
  const n = document.createElement("div");
  n.className = "note-maquette";
  n.setAttribute("style", style);
  n.innerHTML = texte;
  document.querySelector(".ecran").appendChild(n);
}

// Générateur pseudo-aléatoire déterministe : chaque rendu donne la même image.
function alea(graine) {
  let s = graine >>> 0;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// Marche aléatoire d’exemple qui part de `depart` et finit à `depart × (1 + finPct / 100)`.
function serie(graine, n, depart, finPct, vol = 0.0016) {
  const r = alea(graine);
  const v = [depart];
  let elan = 0;
  for (let i = 1; i < n; i++) {
    elan = elan * 0.82 + (r() - 0.5) * vol;
    v.push(v[i - 1] * (1 + elan));
  }
  const ecart = depart * (1 + finPct / 100) - v[n - 1];
  return v.map((x, i) => x + (ecart * i) / (n - 1));
}

function chemin(valeurs, x0, y0, l, h, min, max, nTotal = valeurs.length) {
  const pas = l / (nTotal - 1);
  return valeurs
    .map((v, i) => `${i ? "L" : "M"}${(x0 + i * pas).toFixed(1)} ${(y0 + h - ((v - min) / (max - min)) * h).toFixed(1)}`)
    .join(" ");
}

function bornes(valeurs, marge = 0.08) {
  const min = Math.min(...valeurs);
  const max = Math.max(...valeurs);
  const m = (max - min) * marge || 1;
  return [min - m, max + m];
}

function miniCourbe(valeurs, l, h, couleur, base) {
  const tout = base == null ? valeurs : valeurs.concat([base]);
  const [min, max] = bornes(tout, 0.1);
  const d = chemin(valeurs, 2, 2, l - 4, h - 4, min, max);
  let ligneBase = "";
  if (base != null) {
    const y = 2 + (h - 4) - ((base - min) / (max - min)) * (h - 4);
    ligneBase = `<path d="M2 ${y.toFixed(1)}H${l - 2}" stroke="rgba(255,255,255,.55)" stroke-width="1.5" stroke-dasharray="4 5"/>`;
  }
  return `<svg width="${l}" height="${h}" aria-hidden="true">${ligneBase}<path d="${d}" fill="none" stroke="${couleur}" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
}

function couleur(v) {
  const nom = v > 0 ? "--hausse" : v < 0 ? "--baisse" : "--aide";
  return getComputedStyle(document.body).getPropertyValue(nom).trim();
}

// Favoris d’exemple. Scène : mardi 1er décembre 2026, 20:45 à Paris.
// Les cours de Paris sont des clôtures (hypothèse du plan Venture), les cours américains portent leur heure.
// `court` : ce qui s’affiche en premier hors de l’accueil (ticker de la place ou nom court de l’indice).
const FAVORIS = [
  { s: "AAPL", court: "AAPL", nom: "Apple Inc.", px: 234.1, dev: "USD", v: 1.25, heure: "20:45", graine: 11 },
  { s: "TSLA", nom: "Tesla, Inc.", px: 352.8, dev: "USD", v: -1.92, heure: "20:45", graine: 23 },
  { s: "SPCX", nom: "", px: null, dev: "USD", v: null, heure: null, graine: 5 },
  { s: "BTC-USD", nom: "Bitcoin USD", px: 97450, dev: "USD", v: 2.1, heure: "20:44", graine: 37 },
  { s: "^GSPC", court: "S&P 500", lieu: "New York", nom: "S&P 500", px: 6012.35, dev: null, v: -0.18, heure: "20:45", graine: 41 },
  { s: "^FCHI", court: "CAC 40", lieu: "Euronext Paris", nom: "CAC 40", px: 8150.11, dev: null, v: 0.62, cloture: "01/12", graine: 53 },
  { s: "MC.PA", court: "MC", nom: "LVMH", px: 612.4, dev: "EUR", v: 1.4, cloture: "01/12", graine: 67 },
];
