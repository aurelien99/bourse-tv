#!/usr/bin/env python3
"""Vérifie la taille réelle de chaque PNG de docs/design/maquettes en lisant l’en-tête IHDR.

Bibliothèque standard seulement. Code de sortie 1 si un fichier manque ou n’a pas la taille attendue.
Usage : python3 docs/design/maquettes/source/verifier-dimensions.py
"""
import struct
import sys
from pathlib import Path

DOSSIER = Path(__file__).resolve().parent.parent

ATTENDU = {
    "maquette-accueil.png": (1920, 1080),
    "maquette-accueil-bleu-orange.png": (1920, 1080),
    "maquette-fiche-fr.png": (1920, 1080),
    "maquette-fiche-fr-cloture.png": (1920, 1080),
    "maquette-fiche-de.png": (1920, 1080),
    "maquette-fiche-ja.png": (1920, 1080),
    "maquette-galerie.png": (1920, 1080),
    "maquette-top-shelf.png": (1920, 1080),
    "maquette-constellation.png": (1920, 1080),
    "maquette-match.png": (1920, 1080),
    # Rangée par sections, tailles réelles @2x (HIG Top Shelf). Par défaut sans prix ; « -avec-prix » : alternative.
    "maquette-top-shelf-16-9.png": (1816, 1024),
    "maquette-top-shelf-carre.png": (1216, 1216),
    "maquette-top-shelf-affiche.png": (808, 1216),
    "maquette-top-shelf-16-9-avec-prix.png": (1816, 1024),
    "maquette-top-shelf-carre-avec-prix.png": (1216, 1216),
    "maquette-top-shelf-affiche-avec-prix.png": (808, 1216),
    # Image statique de repli : 2320×720 pt, @1x et @2x.
    "maquette-top-shelf-statique-1x.png": (2320, 720),
    "maquette-top-shelf-statique-2x.png": (4640, 1440),
}


def taille_png(chemin: Path) -> tuple[int, int]:
    with chemin.open("rb") as f:
        tete = f.read(24)
    if tete[:8] != b"\x89PNG\r\n\x1a\n" or tete[12:16] != b"IHDR":
        raise ValueError("pas un PNG")
    return struct.unpack(">II", tete[16:24])


def main() -> int:
    erreurs = 0
    print(f"{'fichier':42} {'attendu':>11} {'mesuré':>11}  état")
    for nom, attendu in ATTENDU.items():
        chemin = DOSSIER / nom
        if not chemin.exists():
            print(f"{nom:42} {attendu[0]:>5}×{attendu[1]:<5} {'absent':>11}  ÉCHEC")
            erreurs += 1
            continue
        mesure = taille_png(chemin)
        ok = mesure == attendu
        erreurs += 0 if ok else 1
        print(f"{nom:42} {attendu[0]:>5}×{attendu[1]:<5} {mesure[0]:>5}×{mesure[1]:<5}  {'OK' if ok else 'ÉCHEC'}")
    autres = sorted(p.name for p in DOSSIER.glob("*.png") if p.name not in ATTENDU)
    for nom in autres:
        print(f"{nom:42} {'non listé':>11}  ÉCHEC")
        erreurs += 1
    print(f"{len(ATTENDU)} fichiers attendus, {erreurs} écart(s).")
    return 1 if erreurs else 0


if __name__ == "__main__":
    sys.exit(main())
