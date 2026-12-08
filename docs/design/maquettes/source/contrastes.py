#!/usr/bin/env python3
"""Mesure les contrastes des palettes de Bourse TV (bibliothèque standard seulement).

Usage : python3 docs/design/maquettes/source/contrastes.py

Ratio de contraste : formule WCAG 2.x (luminance relative, (L1 + 0,05) / (L2 + 0,05)).
Daltonisme : matrices de Machado, Oliveira et Fernandes (2009), sévérité 1,0,
appliquées en RVB linéaire. Écart de couleur : ΔE CIE76 dans L*a*b* (D65).
"""

NOIR = "#000000"
BLANC = "#FFFFFF"

PALETTES = {
    "vert-rouge": {"hausse": "#30D158", "baisse": "#FF453A", "hausse_fond": "#107634", "baisse_fond": "#B02020"},
    "bleu-orange": {"hausse": "#409CFF", "baisse": "#FF9F0A", "hausse_fond": "#0A5AC2", "baisse_fond": "#A64B00"},
}
# Variantes proposées pour « Augmenter le contraste » : fonds de pastille plus sombres.
CONTRASTE_ELEVE = {
    "vert-rouge": {"hausse_fond": "#0B5A27", "baisse_fond": "#8E1A1A"},
    "bleu-orange": {"hausse_fond": "#08489C", "baisse_fond": "#7F3A00"},
}
AUTRES = [
    ("Texte d’aide (blanc 80 %) sur noir", "#CCCCCC", NOIR),
    ("Texte discret (blanc 55 %) sur noir", "#8C8C8C", NOIR),
    ("Blanc sur carte (#161618)", BLANC, "#161618"),
    ("Texte d’aide sur carte (#161618)", "#CCCCCC", "#161618"),
    ("Blanc sur carte focalisée (#2C2C2E)", BLANC, "#2C2C2E"),
    ("Pastille stable : blanc sur #545458", BLANC, "#545458"),
]

MACHADO = {
    "protanopie": [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
    "deutéranopie": [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
    "tritanopie": [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]],
}


def rvb(hexa):
    hexa = hexa.lstrip("#")
    return [int(hexa[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def lineaire(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def gamma(c):
    c = min(max(c, 0.0), 1.0)
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def luminance_lin(lin):
    r, v, b = lin
    return 0.2126 * r + 0.7152 * v + 0.0722 * b


def ratio_lin(a, b):
    la, lb = sorted((luminance_lin(a), luminance_lin(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def ratio(a, b):
    return ratio_lin([lineaire(c) for c in rvb(a)], [lineaire(c) for c in rvb(b)])


def simuler(hexa, matrice):
    lin = [lineaire(c) for c in rvb(hexa)]
    sortie = [sum(m * c for m, c in zip(ligne, lin)) for ligne in matrice]
    return [lineaire(gamma(c)) for c in sortie]


def lab(lin):
    x = (0.4124 * lin[0] + 0.3576 * lin[1] + 0.1805 * lin[2]) / 0.95047
    y = 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]
    z = (0.0193 * lin[0] + 0.1192 * lin[1] + 0.9505 * lin[2]) / 1.08883

    def f(t):
        return t ** (1 / 3) if t > 216 / 24389 else (24389 / 27 * t + 16) / 116

    fx, fy, fz = f(x), f(y), f(z)
    return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)


def delta_e(a, b):
    return sum((p - q) ** 2 for p, q in zip(lab(a), lab(b))) ** 0.5


def fr(x, dec=2):
    return f"{x:.{dec}f}".replace(".", ",")


def etat(r, seuil=4.5):
    return "conforme" if r >= seuil else "insuffisant"


def main():
    print("## Contrastes WCAG\n")
    print("| Palette | Paire | Ratio | 4,5:1 |")
    print("|---|---|---|---|")
    for nom, p in PALETTES.items():
        for libelle, avant, fond in [
            ("hausse sur noir", p["hausse"], NOIR),
            ("baisse sur noir", p["baisse"], NOIR),
            ("blanc sur pastille hausse", BLANC, p["hausse_fond"]),
            ("blanc sur pastille baisse", BLANC, p["baisse_fond"]),
            ("blanc sur pastille hausse, contraste élevé", BLANC, CONTRASTE_ELEVE[nom]["hausse_fond"]),
            ("blanc sur pastille baisse, contraste élevé", BLANC, CONTRASTE_ELEVE[nom]["baisse_fond"]),
        ]:
            r = ratio(avant, fond)
            print(f"| {nom} | {libelle} ({avant} / {fond}) | {fr(r)}:1 | {etat(r)} |")
    for libelle, avant, fond in AUTRES:
        r = ratio(avant, fond)
        print(f"| commun | {libelle} | {fr(r)}:1 | {etat(r)} |")

    print("\n## Hausse contre baisse, vision simulée\n")
    print("| Palette | Vision | ΔE CIE76 hausse/baisse | Ratio de luminance hausse/baisse | Pire contraste sur noir |")
    print("|---|---|---|---|---|")
    for nom, p in PALETTES.items():
        visions = [("normale", None)] + list(MACHADO.items())
        for vision, m in visions:
            if m is None:
                h = [lineaire(c) for c in rvb(p["hausse"])]
                b = [lineaire(c) for c in rvb(p["baisse"])]
            else:
                h, b = simuler(p["hausse"], m), simuler(p["baisse"], m)
            noir = [0.0, 0.0, 0.0]
            pire = min(ratio_lin(h, noir), ratio_lin(b, noir))
            print(f"| {nom} | {vision} | {fr(delta_e(h, b), 1)} | {fr(ratio_lin(h, b))}:1 | {fr(pire)}:1 |")


if __name__ == "__main__":
    main()
