# Don't Read Me

You read it. Welcome.

**Bourse TV** is a free stock market app for Apple TV. It shows your favourite stocks, indices and ETFs on the big screen in the living room, with the remote as the only input. No account, no ads, no in-app purchases.

The images below are design mockups, not screenshots. The prices on them are sample data.

![Home screen mockup](docs/design/maquettes/maquette-accueil.png)

![Le Match mockup](docs/design/maquettes/maquette-match.png)

## What it does

- A favourites list with price, change and a small chart, plus a detail view with the chart for the selected period.
- Full screen "shows" for the living room: Horizon, Projecteur, Diaporama, Mosaïque, Ruban, Bougies, Orbite, Balance, La Constellation and Le Match, plus a shuffle mode. Nothing starts on its own: you pick a show, and Menu leaves it.
- Search to add a stock, an index or an ETF. Favourites stay on the Apple TV.
- Settings for number and date formats.
- 8 languages: French, English, German, Spanish, Italian, Japanese, Portuguese and Simplified Chinese.

A Next.js preview of the interface lives at the root of the repo (`app/`, `components/`, `lib/`). The native tvOS app is in `appletv/`.

## Status

The app has been built with Xcode and its 100 tests pass. It is not published on the App Store yet.

## Data

Quotes come from the public Yahoo Finance endpoints. No API key is needed, and none is stored in this repo. The quotes are delayed. They are shown for information only and are not investment advice.

Bourse TV is not affiliated with, endorsed by or sponsored by Yahoo. Yahoo and Yahoo Finance are trademarks of their owner.

When the service does not answer, the web preview falls back to fixed sample values, and its home screen shows a "Données d'exemple" badge.

The screens show the line "Yahoo Finance public data, delayed, for information only".

Market data belongs to its providers. This licence covers the code, not the data.

## Build

Apple TV app (on a Mac):

1. Open `appletv/Bourse.xcodeproj` in Xcode 16 or later.
2. Pick an Apple TV simulator and run.
3. For a real Apple TV, choose your own team in Signing & Capabilities. The project ships with no team.

In the simulator, the arrow keys, Return and Escape act as the remote.

Web preview:

```bash
npm install
npm run dev
```

The preview runs on port 3847.

## Vibe coded

Vibe coded by a solo dad with Grok Bot and Grok Build. The dad did the thinking and the decisions. The bots did most of the typing, one pull request at a time. The kids did the quality control by walking in at the worst moment.

## Licence

MIT. See [LICENSE](LICENSE). Copyright 2026 Orel SAS.

## Support

If Bourse TV ends up on your TV and you like it, donation links are coming soon.

## En français

Bourse TV est une app gratuite de cours de bourse pour l’Apple TV : tes favoris (actions, indices, ETF) sur l’écran du salon, pilotés à la télécommande. Pas de compte, pas de pub, pas d’achat intégré.

Pour compiler l’app native, ouvre `appletv/Bourse.xcodeproj` avec Xcode et lance-la sur un simulateur Apple TV. Pour une vraie Apple TV, choisis ta propre équipe dans Signing & Capabilities.

Les cours viennent des adresses publiques de Yahoo Finance, sans clé d’API. Ils sont différés, donnés à titre d’information seulement et ne constituent pas un conseil en investissement. Bourse TV n’est ni affiliée à Yahoo, ni approuvée par Yahoo.

L’app a été compilée avec Xcode et ses 100 tests passent. Elle n’est pas encore publiée sur l’App Store.

Vibe codé par un papa solo avec Grok Bot et Grok Build.

Licence MIT, copyright 2026 Orel SAS. Les liens de don arrivent bientôt.
