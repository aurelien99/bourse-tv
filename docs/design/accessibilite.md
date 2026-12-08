# Accessibilité et inclusivité

Statut : proposition de design, version du 01/12/2026, mise à jour le 02/12/2026. La Constellation et Le Match sont codés le 02/12 (modèles testés, vues non compilées) : leurs phrases ci-dessous sont celles du code, avec les données d’exemple. Les autres écrans restent une proposition. VoiceOver sur l’Apple TV : non vérifié. Sources : `sources.md`. Ratios de contraste mesurés par `maquettes/source/contrastes.py` (bibliothèque standard de Python, aucune dépendance ajoutée).

## Principes

1. Une phrase par élément, qui dit toujours la fraîcheur du cours.
2. L’ordre de lecture suit l’ordre visuel. Une carte, un en-tête de fiche ou un camp du Match se lisent d’un bloc [A7] [D8].
3. Chaque courbe a un résumé parlé et un Audio Graph (`AXChartDescriptor`, tvOS 15 et plus) [A5] [D4] [D5].
4. Hausse et baisse ne reposent jamais sur la couleur seule : flèche, signe, forme ou trait [A4].
5. Texte plus grand, Augmenter le contraste et Réduire les animations sont pris en charge sur chaque écran [A4].
6. Nombres et dates localisés dans les 8 langues, avec les séparateurs de `FormatStore.swift`.
7. Pas de termes subjectifs dans les résumés (« rapidement », « presque ») : des valeurs. Des dates en toutes lettres (« 1er décembre », pas « 01/12 ») [A5].

## Forme des phrases VoiceOver

Modèle FR : `<nom>, <prix>, en hausse de <variation>, <fraîcheur>.`

Modèle EN : `<name>, <price>, up <change>, <freshness>.`

- Le nom parlé est le nom lisible (« LVMH », « Apple »), pas le ticker brut. Le ticker est lu quand il n’y a pas de nom (« SPCX »).
- Le prix est lu avec sa devise en toutes lettres : « 612,40 euros », « 234,10 dollars américains ». Les indices n’ont pas de devise.
- La variation dit le sens en mots : « en hausse de », « en baisse de », « stable ». Le signe et la flèche ne sont pas lus.
- La fraîcheur est obligatoire : « cours de 20 h 45 » ou « cours de clôture du 1er décembre ». « Cours différés » ne s’ajoute que si la source documente un délai pour ce symbole (décision du 01/12). Jamais « temps réel ».
- Exemple du brief, au format retenu : « LVMH, 612,40 euros, en hausse de 1,40 %, cours de clôture du 1er décembre. »

## Catalogue par écran

Les exemples reprennent les données d’exemple des maquettes. Les traductions EN sont proposées ; es, de, it, pt, zh-Hans et ja sont à traduire (liste en fin de section).

### Accueil

| Élément | Trait | FR | EN |
| --- | --- | --- | --- |
| Titre | En-tête | « Bourse » | « Bourse » (nom de l’app, non traduit) |
| État des marchés | Texte | « New York ouvert. Données publiques Yahoo Finance, différées, à titre d’information seulement. » | « New York open. Yahoo Finance public data, delayed, for information only. » |
| Bouton Spectacle | Bouton | « Spectacle », indice « Lance un spectacle plein écran » | « Show », hint « Starts a full-screen show » |
| Bouton À propos | Bouton | « À propos » | « About » |
| Bouton Réglages | Bouton | « Réglages » | « Settings » |
| Horloge | Texte | « 20 h 45, mardi 1er décembre » (écrit « mar. 1 déc. » à l’écran, par `MarketFormat`) | « 8:45 PM, Tuesday, December 1 » |
| Carte avec cours | Bouton, un seul bloc | « Apple, 234,10 dollars américains, en hausse de 1,25 %, cours de 20 h 45. » | « Apple, 234.10 US dollars, up 1.25%, price as of 8:45 PM. » |
| Carte de clôture | Bouton, un seul bloc | « LVMH, 612,40 euros, en hausse de 1,40 %, cours de clôture du 1er décembre. » | « LVMH, 612.40 euros, up 1.40%, closing price of December 1. » |
| Carte sans cours | Bouton, un seul bloc | « SPCX, cours indisponible. » | « SPCX, price unavailable. » |
| Actions de la carte | Actions personnalisées | « Monter », « Descendre », « Supprimer » | « Move up », « Move down », « Remove » |
| Aperçu à droite | Un bloc, puis la courbe | « Apple, NASDAQ, en dollars, marché ouvert. 234,10 dollars américains, en hausse de 1,25 % aujourd’hui, cours de 20 h 45. » | « Apple, NASDAQ, in US dollars, market open. 234.10 US dollars, up 1.25% today, price as of 8:45 PM. » |
| Courbe de l’aperçu | Graphique, Audio Graph | Résumé, voir plus bas | Summary, see below |
| Aide | Texte | « Clic pour ouvrir. Appui long pour monter, descendre ou supprimer. Menu quitte l’application. » | « Click to open. Press and hold to move up, move down or remove. Menu quits the app. » |

Le libellé EN des actions est proposé ; il faut le comparer à `Localizable.xcstrings` de la PR #8 avant tout code.

### Fiche

| Élément | Trait | FR | EN |
| --- | --- | --- | --- |
| Bouton Accueil | Bouton | « Accueil » | « Home » |
| En-tête | Un seul bloc | « AAPL, Apple, 234,10 dollars américains, en hausse de 1,25 % sur 1 jour, cours de 20 h 45. » | « AAPL, Apple, 234.10 US dollars, up 1.25% over 1 day, price as of 8:45 PM. » |
| En-tête, valeur en clôture | Un seul bloc | « MC, LVMH, 612,40 euros, en hausse de 3,12 % sur 1 mois, cours de clôture du 1er décembre. » | « MC, LVMH, 612.40 euros, up 3.12% over 1 month, closing price of December 1. » |
| Période | Bouton, trait « sélectionné » sur la période choisie, indépendant du focus | « 1 jour », « 1 semaine », « 1 mois », « 3 mois », « 6 mois », « 1 an », « 5 ans », « Toute la période » | « 1 day », « 1 week », « 1 month », « 3 months », « 6 months », « 1 year », « 5 years », « All » |
| Courbe | Graphique, Audio Graph | Résumé, voir plus bas | Summary, see below |
| Curseur | Valeur ajustable | « 19 h 10, 232,29 dollars américains » | « 7:10 PM, 232.29 US dollars » |
| Bouton Spectacle | Bouton | « Spectacle » | « Show » |
| Attribution | Texte | « Données publiques Yahoo Finance, différées, à titre d’information seulement » | « Yahoo Finance public data, delayed, for information only » |

Les abréviations visibles (« 1 A », « TOUT ») ne sont jamais lues telles quelles.

### La Constellation

Phrases du code (`ConstellationModel.summary` et `spoken`), chiffres de `ConstellationSample`. Dates lues en toutes lettres (`MarketFormat.spokenDay`).

| Élément | FR | EN |
| --- | --- | --- |
| Écran entier (en-tête, un bloc) | « La Constellation. CAC 40. 28 en hausse, 11 en baisse, 1 sans variation. Cours de clôture du 1 décembre. Taille : capitalisation. » | « The Constellation. CAC 40. 28 up, 11 down, 1 unchanged. Closing price on December 1. Size: market cap. » |
| Secteur choisi (gauche ou droite) | Annonce du nom : « Industrie », « Tous les secteurs » | « Industrials », « All sectors » |
| Étoile (rotor « Étoiles ») | « LVMH, en hausse de 1,86 %, cours de clôture du 1 décembre. Consommation cyclique. » | « LVMH, up 1.86%, closing price on December 1. Consumer Cyclical. » |
| Étoile sans capitalisation | « Bureau Veritas, en hausse de 0,19 %, cours de clôture du 1 décembre. Industrie. Capitalisation indisponible. » | « Bureau Veritas, up 0.19%, closing price on December 1. Industrials. Market cap unavailable. » |
| Panneau « Valeurs exactes » | Une ligne focalisable par étoile, même phrase, puis Audio Graph (`AXChartDescriptor`) | Same sentence per row, then Audio Graph |

### Le Match

Phrase du code (`MatchModel.spoken`), chiffres de `MatchSample`.

| Élément | FR | EN |
| --- | --- | --- |
| Écran entier (en-tête, un bloc) | « Le Match. MC contre CAC 40. MC, en hausse de 0,86 %, cours de clôture du 1 décembre. CAC 40, en hausse de 0,52 %, cours de clôture du 1 décembre. MC en tête. Écart en points de pourcentage : 0,34. Changements de tête : 4. Tracé commun de 09:00 à 17:25. » | « The Match. MC vs CAC 40. MC, up 0.86%, closing price on December 1. CAC 40, up 0.52%, closing price on December 1. MC ahead. Gap in percentage points: 0.34. Lead changes: 4. Shared trace from 09:00 to 17:25. » |
| Égalité | « … AAPL, en hausse de 0,41 %, cours de 20:45. S&P 500, en hausse de 0,41 %, cours de 20:45. Égalité. … » | « … AAPL, up 0.41%, price at 20:45. S&P 500, up 0.41%, price at 20:45. Tie. … » |
| Horaires différents | « … Horaires différents : CAC 40 clôture du 01/12, S&P 500 cours de 20:45. » | « … Different hours: CAC 40 close on 01/12, S&P 500 price at 20:45. » |
| Indisponible | « Le Match. CAC 40 contre S&P 500. Indisponible : aucun cours reçu pour CAC 40 ni pour S&P 500. » | « The Match. CAC 40 vs S&P 500. Unavailable: no price received for CAC 40 or S&P 500. » |
| Changement de duel (gauche ou droite) | Annonce de la phrase de l’écran entier du nouveau duel | Same |
| Panneau « Valeurs exactes » | Pour chaque camp : variation, cours, clôture précédente, heure ; puis Audio Graph (axe x « Heure », axe y « Variation », une série par camp) | Same |

Pas d’annonce à chaque changement de tête : le compte est dans la phrase de l’écran, relue par un nouveau balayage.

Les annonces (secteur choisi, changement de duel, passage en retard) passent par `AccessibilityNotification.Announcement`, disponible à partir de tvOS 17.0 [D14]. La cible de déploiement de l’app est tvOS 17.0 : l’annonce est donc disponible partout. Le libellé de l’écran est aussi mis à jour, pour qu’un nouveau balayage de VoiceOver relise l’état même si l’annonce a été manquée.

### Top Shelf

Le titre de chaque tuile commence par le ticker et contient la fraîcheur : « AAPL · 20:45 », « MC · clôture du 01/12 », « CAC 40 · clôture du 01/12 ». Les tuiles par défaut ne montrent ni prix ni niveau. La lecture des tuiles du Top Shelf par VoiceOver dépend du système ; ce que VoiceOver lit exactement est non vérifié. Les tuiles n’ont aucun texte qui ne figure pas aussi dans le titre.

### Galerie

| Élément | Trait | FR | EN |
| --- | --- | --- | --- |
| Tuile | Bouton | « Horizon, dernier spectacle utilisé », indice : la phrase du spectacle | « Horizon, last show used », hint: the show’s description |
| Aide | Texte | « Clic pour lancer le spectacle. Menu revient à l’accueil. » | « Click to start the show. Menu returns to Home. » |

### Réglages

| Élément | FR | EN |
| --- | --- | --- |
| Palette | « Couleurs de hausse et de baisse, vert et rouge » ou « … bleu et orange ». En zh-Hans, la phrase de la palette vert-rouge dit que la hausse est rouge et la baisse verte | « Up and down colors, green and red » or « … blue and orange » |

### Langues restantes

es, de, it, pt, zh-Hans et ja : toutes les phrases ci-dessus sont à traduire. Les mots déjà au catalogue sont repris tels quels : « Indisponible » (No disponible, Nicht verfügbar, Non disponibile, Indisponível, 不可用, 利用できません), « Cours différés » (DE : Verzögerte Kurse, seulement si un délai est documenté), « Spectacle » (DE : Schau), « Accueil » (DE : Start). Une relecture par une personne de chaque langue est recommandée.

## Ordre de lecture et regroupements

| Écran | Ordre |
| --- | --- |
| Accueil | Titre, état des marchés, boutons de l’en-tête de gauche à droite, horloge, « Favoris », cartes de haut en bas, aperçu, courbe, aide |
| Fiche | Accueil, en-tête (un bloc), périodes de gauche à droite, courbe, Spectacle, aide, attribution |
| Galerie | Accueil, titre, tuiles de gauche à droite et de haut en bas, aide |
| Spectacles | Écran entier (un bloc), puis panneau « Valeurs exactes » s’il est ouvert, ligne par ligne |

- Regroupement : `accessibilityElement(children: .ignore)` avec un libellé composé pour une carte ou un en-tête, tvOS 13 et plus [D8].
- Ordre forcé si la mise en page le casse : `accessibilitySortPriority`, tvOS 14 et plus [D9].
- Détails secondaires d’une carte (place, devise, heure exacte) : `accessibilityCustomContent`, tvOS 16 et plus [D10].
- La HIG dit que VoiceOver lit dans l’ordre de lecture de la langue, de haut en bas et de gauche à droite en anglais des États-Unis [A7].

## Courbes : résumé parlé et Audio Graphs

Résumé, modèle FR : « Courbe du jour d’Apple, de 15 h 30 à 20 h 45. Ouverture 231,21 dollars, plus bas 230,02 à 16 h 50, plus haut 234,62 à 20 h 10, dernier cours 234,10, en hausse de 1,25 % sur la clôture précédente. »

Modèle EN : « Apple intraday chart, 3:30 PM to 8:45 PM. Open 231.21 dollars, low 230.02 at 4:50 PM, high 234.62 at 8:10 PM, last 234.10, up 1.25% from previous close. »

Les valeurs de ces deux phrases sont des exemples. Le résumé ne qualifie jamais la courbe (pas de « forte hausse »).

Audio Graph de la fiche [D4] [D5] [D6] :

| Partie | Contenu |
| --- | --- |
| Titre | « Apple, 1 jour » |
| Résumé | La phrase ci-dessus |
| Axe x | `AXNumericDataAxisDescriptor`, heure de la séance, libellé « Heure », valeurs lues « 15 h 30 » |
| Axe y | `AXNumericDataAxisDescriptor`, prix, libellé « Cours en dollars américains », bornes de la courbe |
| Série | `AXDataSeriesDescriptor`, nom « Cours », continue, un point par barre de la période |
| Ligne de clôture précédente | Mentionnée dans le résumé, pas comme une série |

Disponibilité : `AXChartDescriptor`, `AXDataSeriesDescriptor`, `AXNumericDataAxisDescriptor` et `accessibilityChartDescriptor` sont listés à partir de tvOS 15 [D4] [D5] [D7]. Les mini-courbes des cartes n’ont pas d’Audio Graph : la phrase de la carte suffit, comme le permet la HIG pour une petite courbe dans un bouton [A5].

Le Match expose aussi sa courbe de séance comme Audio Graph, dans le panneau « Valeurs exactes ».

## Texte plus grand

La HIG demande de pouvoir agrandir le texte d’au moins 200 % [A4]. tvOS fournit `dynamicTypeSize` à partir de tvOS 15 [D12].

| Écran | Au plus grand texte |
| --- | --- |
| Accueil | Une seule colonne : l’aperçu de droite disparaît. Les cartes grandissent en hauteur, le nom passe sous le ticker, la mini-courbe disparaît. L’aperçu de la carte suivante disparaît s’il coupe un chiffre. Le prix et la variation ne sont jamais tronqués |
| Fiche | Les périodes passent sur leur propre ligne, sous l’identité. La courbe garde au moins 360 pt de haut |
| Galerie | 3 puis 2 colonnes, défilement vertical par rangée entière. Le titre d’une tuile passe sur 2 lignes, jamais tronqué |
| Spectacles | Les textes suivent le facteur borné à 1,35 (`tvFont`). Le grand pourcentage du Match se réduit pour tenir sur une ligne, jamais sous 23 pt. Les lignes de 23 à 29 pt grandissent ; dans le panneau de La Constellation, « Marktkapitalisierung nicht verfügbar » passe sur 2 lignes |
| Réglages | Inchangé, déjà en liste |

## Augmenter le contraste

`colorSchemeContrast` vaut `.increased` quand le réglage est actif, tvOS 13 et plus [D12]. La HIG demande au moins un schéma plus contrasté si le contraste minimum n’est pas atteint par défaut [A4] ; il l’est déjà, ce mode va plus loin :

- Fonds de pastille plus sombres : vert-rouge `#0B5A27` et `#8E1A1A`, bleu-orange `#08489C` et `#7F3A00` (ratios mesurés ci-dessous).
- Texte d’aide et texte discret en blanc pur.
- Bordure de 2 pt en blanc à 40 % autour des cartes.
- Lignes tiretées (clôture précédente) en trait plein de 3 pt.
- Spectacles : halos et reflets retirés, comme en mode réduit. Contour blanc de 2 pt autour des disques de La Constellation. Codé pour Réduire la transparence (`ShowMotion`) ; pas encore relié à Augmenter le contraste.
- `accessibilityReduceTransparency` (tvOS 13 et plus) : les panneaux deviennent opaques [D12]. Le rendu du Liquid Glass reste géré par le système.

## Réduire les animations

`accessibilityReduceMotion`, tvOS 13 et plus [D12]. La HIG demande de réduire les animations automatiques et répétées, de remplacer les déplacements par des fondus et d’éviter les animations de flou [A4]. Ce que nous faisons :

| Écran | Mode réduit |
| --- | --- |
| Accueil et fiche | Pas d’animation de courbe à l’arrivée d’un cours. Le focus reste celui du système |
| La Constellation | Aucun scintillement ni dérive. Choix de secteur instantané, sans fondu |
| Le Match | Le tracé apparaît d’un coup, sans course. L’étiquette « En tête » change de camp d’un coup. Changement de duel sans fondu |

Dans les deux modes : aucun scintillement, aucun clignotement, aucune oscillation entretenue [A4] [A6].

## Différencier sans couleur

`accessibilityDifferentiateWithoutColor`, tvOS 13 et plus [D12]. Bourse TV distingue déjà toujours hausse et baisse par la flèche, le signe et la forme. Quand le réglage est actif, la pastille ajoute le mot « hausse » ou « baisse » à l’accueil si la place le permet.

## Palettes et contrastes mesurés

Résultat de `python3 docs/design/maquettes/source/contrastes.py` (formule WCAG 2.x, seuil 4,5:1 sur fond noir demandé par le brief ; la HIG donne 4,5:1 pour le texte jusqu’à 17 pt et 3:1 au-delà [A4]).

| Palette | Paire | Ratio | 4,5:1 |
| --- | --- | --- | --- |
| vert-rouge | hausse sur noir (`#30D158` / `#000000`) | 10,39:1 | conforme |
| vert-rouge | baisse sur noir (`#FF453A` / `#000000`) | 6,16:1 | conforme |
| vert-rouge | blanc sur pastille hausse (`#FFFFFF` / `#107634`) | 5,73:1 | conforme |
| vert-rouge | blanc sur pastille baisse (`#FFFFFF` / `#B02020`) | 6,83:1 | conforme |
| vert-rouge | blanc sur pastille hausse, contraste élevé (`#FFFFFF` / `#0B5A27`) | 8,38:1 | conforme |
| vert-rouge | blanc sur pastille baisse, contraste élevé (`#FFFFFF` / `#8E1A1A`) | 9,08:1 | conforme |
| bleu-orange | hausse sur noir (`#409CFF` / `#000000`) | 7,42:1 | conforme |
| bleu-orange | baisse sur noir (`#FF9F0A` / `#000000`) | 10,22:1 | conforme |
| bleu-orange | blanc sur pastille hausse (`#FFFFFF` / `#0A5AC2`) | 6,45:1 | conforme |
| bleu-orange | blanc sur pastille baisse (`#FFFFFF` / `#A64B00`) | 5,79:1 | conforme |
| bleu-orange | blanc sur pastille hausse, contraste élevé (`#FFFFFF` / `#08489C`) | 8,69:1 | conforme |
| bleu-orange | blanc sur pastille baisse, contraste élevé (`#FFFFFF` / `#7F3A00`) | 8,37:1 | conforme |
| commun | Texte d’aide (blanc 80 %) sur noir | 13,08:1 | conforme |
| commun | Texte discret (blanc 55 %) sur noir | 6,25:1 | conforme |
| commun | Blanc sur carte (`#161618`) | 18,07:1 | conforme |
| commun | Texte d’aide sur carte (`#161618`) | 11,25:1 | conforme |
| commun | Blanc sur carte focalisée (`#2C2C2E`) | 13,94:1 | conforme |
| commun | Pastille stable : blanc sur `#545458` | 7,54:1 | conforme |

En zh-Hans, la palette vert-rouge échange les rôles (décision du 01/12) : hausse `#FF453A`, baisse `#30D158`, fonds de pastille `#B02020` en hausse et `#107634` en baisse. Les couleurs étant les mêmes, les ratios ci-dessus restent valables.

### Vision des couleurs simulée

Simulation par les matrices de Machado, Oliveira et Fernandes (2009), sévérité maximale, en RVB linéaire. ΔE CIE76 : écart de couleur entre hausse et baisse (au-delà de 10 environ, la différence se voit nettement ; ce seuil est un ordre de grandeur, pas une norme).

| Palette | Vision | ΔE hausse/baisse | Ratio de luminance hausse/baisse | Pire contraste sur noir |
| --- | --- | --- | --- | --- |
| vert-rouge | normale | 134,7 | 1,68:1 | 6,16:1 |
| vert-rouge | protanopie | 38,4 | 2,62:1 | 4,30:1 |
| vert-rouge | deutéranopie | 14,7 | 1,32:1 | 7,39:1 |
| vert-rouge | tritanopie | 135,7 | 1,94:1 | 5,34:1 |
| bleu-orange | normale | 135,9 | 1,38:1 | 7,42:1 |
| bleu-orange | protanopie | 123,2 | 1,05:1 | 8,34:1 |
| bleu-orange | deutéranopie | 138,2 | 1,64:1 | 6,83:1 |
| bleu-orange | tritanopie | 86,8 | 1,10:1 | 8,25:1 |

Lecture :

- En deutéranopie simulée, le vert et le rouge ne s’écartent que de 14,7. C’est la raison d’être de la palette bleu-orange, qui garde un écart de 86,8 ou plus dans les trois simulations.
- En protanopie simulée, le rouge baisse tombe à 4,30:1 sur noir, sous 4,5:1. Le texte en baisse reste lisible par sa taille (23 pt et plus, au-dessus des 18 pt pour lesquels la HIG demande 3:1), mais la palette bleu-orange est meilleure pour ces personnes.
- La HIG cite le bleu-orange, comme le rouge-vert, parmi les paires difficiles pour certaines personnes [A4]. La palette bleu-orange n’est donc pas une garantie : la flèche, le signe et la forme restent le premier moyen de lecture.

## Nombres dans les 8 langues

Séparateurs de `Numerals.automaticSeparators` (`FormatStore.swift`), réglage automatique :

| Langue | 8 150,11 | +1,25 % | Remarque |
| --- | --- | --- | --- |
| fr | 8 150,11 | +1,25 % | Insécable U+00A0 pour les milliers et avant % |
| en | 8,150.11 | +1.25% | |
| es | 8.150,11 | +1,25 % | |
| de | 8.150,11 | +1,25 % | |
| it | 8.150,11 | +1,25 % | |
| pt (Portugal) | 8 150,11 | +1,25 % | pt-BR : 8.150,11 |
| zh-Hans | 8,150.11 | +1.25% | |
| ja | 8,150.11 | +1.25% | |

Suisse : apostrophe ’ pour les milliers (code existant). La voix de VoiceOver lit ces nombres selon la langue du système ; la lecture exacte dans chaque langue est non vérifiée.
