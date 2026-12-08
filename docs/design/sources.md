# Sources

Pages lues le 01/12/2026. Les pages de la HIG et de la documentation Apple ont été lues par leur version JSON (`https://developer.apple.com/tutorials/data/…`), le site affichant son texte en JavaScript. Les citations sont en anglais, mot pour mot. Un point marqué « non vérifié » dans les autres fichiers n’a pas de source ici.

## Human Interface Guidelines (Apple)

| N° | Page | URL | Citation utilisée |
| --- | --- | --- | --- |
| A1 | Materials | https://developer.apple.com/design/human-interface-guidelines/materials | « Don’t use Liquid Glass in the content layer. » ; « In tvOS, Liquid Glass appears throughout navigation elements and system experiences such as Top Shelf and Control Center. Certain interface elements, like image views and buttons, adopt Liquid Glass when they gain focus. » ; « tvOS continues to provide standard materials, which you can use to help define structure in the content layer. » |
| A2 | Layout | https://developer.apple.com/design/human-interface-guidelines/layout | « Inset primary content 60 points from the top and bottom of the screen, and 80 points from the sides. » |
| A3 | Typography | https://developer.apple.com/design/human-interface-guidelines/typography | Tableau des tailles : « tvOS \| 29 pt \| 23 pt » (défaut, minimum). Styles tvOS : Title 1 76, Title 2 57, Title 3 48, Headline 38, Subtitle 1 38, Callout 31, Body 29, Caption 1 25, Caption 2 23 (points). « Dynamic Type is a system-level feature in iOS, iPadOS, tvOS, visionOS, and watchOS » |
| A4 | Accessibility | https://developer.apple.com/design/human-interface-guidelines/accessibility | « tvOS \| 66x66 pt \| 56x56 pt » (taille de contrôle par défaut, minimum) ; « give people the option to enlarge text by at least 200 percent » ; tableau WCAG : « Up to 17 pts \| All \| 4.5:1 », « 18 pts \| All \| 3:1 » ; « Convey information with more than color alone. […] people who are color blind may have particular difficulty with pairings such as red-green and blue-orange. » ; « Be cautious with fast-moving and blinking animations. » ; « Replacing transitions in x-, y-, and z-axes with fades to avoid motion » ; « Avoiding animating into and out of blurs » |
| A5 | Charts | https://developer.apple.com/design/human-interface-guidelines/charts | « Avoid relying solely on color to differentiate between different pieces of data » ; « Consider using Audio Graphs to give VoiceOver users more information about your chart. » ; « Avoid using subjective terms. » ; « using “June 6” is clearer than using “6/6” » ; « it can make sense to use a single accessibility label that provides a succinct, high-level description of the chart, such as when you use a small version of a chart in a button » |
| A6 | Motion | https://developer.apple.com/design/human-interface-guidelines/motion | « Add motion purposefully, supporting the experience without overshadowing it. » ; section visionOS : « avoid showing an oscillation that has a frequency of around 0.2 Hz » |
| A7 | VoiceOver | https://developer.apple.com/design/human-interface-guidelines/voiceover | « Specify how elements are grouped, ordered, or linked. » ; « VoiceOver reads elements in the same order people read content in the their active language and locale. » (coquille d’origine conservée) |
| A8 | Focus and selection | https://developer.apple.com/design/human-interface-guidelines/focus-and-selection | « In a full-screen experience, let people use gestures to interact with the content, not to move focus. » ; « tvOS generally uses the parallax effect to give the focused item an appearance of depth and liveliness. » |
| A9 | Remotes | https://developer.apple.com/design/human-interface-guidelines/remotes | « In almost all cases, open the parent of the current screen when people press the Back button. At the top level of an app or game, the parent is the Apple TV Home Screen » |
| A10 | Color | https://developer.apple.com/design/human-interface-guidelines/color | « red communicates danger in some cultures, but has positive connotations in other cultures. » |
| A11 | Top Shelf | https://developer.apple.com/design/human-interface-guidelines/top-shelf | Voir le détail ci-dessous |
| A13 | Inclusion | https://developer.apple.com/design/human-interface-guidelines/inclusion | « Colors often have strong culture-specific meanings » |
| A14 | Designing for tvOS | https://developer.apple.com/design/human-interface-guidelines/designing-for-tvos | « Embrace the tvOS focus system, letting it gently highlight and expand onscreen items » |
| A15 | App Review Guidelines (« Last Updated: October 16, 2026 ») | https://developer.apple.com/app-store/review/guidelines/ | Règle 2.1 (a) : « placeholder text, empty websites, and other temporary content should be scrubbed before submission » |

### Détail A11, Top Shelf

- « Two of the system-provided layout templates […] each include two buttons by default: A primary button intended to begin playback and a More Info button » (les crochets remplacent une incise entre tirets longs : Carousel actions et Carousel details).
- « Avoid showing advertisements or prices. »
- Image statique : « 2320x720 pt (2320x720 px @1x, 4640x1440 px @2x) » ; « tvOS flips and blurs the image, ensuring that it fits into a width of 1920 pixels » ; « Avoid implying interactivity in a static image. »
- Rangée par sections : « can work well to highlight recently viewed content, new content, or favorites » ; « load enough images in a sectioned content row to span the full width of the screen. In addition, include at least one label ».
- Tailles : affiche 404x608 pt réelle, 380x570 pt focalisée, 333x570 pt non focalisée ; carrée 608x608, 570x570, 500x500 pt ; 16:9 908x512, 852x479, 782x440 pt (avec les équivalents @1x et @2x).
- « a 16:9 image scales to 500 pixels high if included in a row with a poster or square image. »
- Bannières : « Provide three to eight images. » ; « all text must be part of the image itself » ; taille réelle 1940x692 pt.

## Documentation des API (Apple)

| N° | API | URL | Disponibilité tvOS lue |
| --- | --- | --- | --- |
| D1 | `PrimitiveButtonStyle.glass` | https://developer.apple.com/documentation/swiftui/primitivebuttonstyle/glass | tvOS 26.0 |
| D2 | `PrimitiveButtonStyle.glassProminent` | https://developer.apple.com/documentation/swiftui/primitivebuttonstyle/glassprominent | tvOS 26.0. « A button style that applies a prominent Liquid Glass effect based on the button’s context. » |
| D3 | `glassEffect(_:in:)` | https://developer.apple.com/documentation/swiftui/view/glasseffect(_:in:) | tvOS 26.0 |
| D4 | `AXChartDescriptor` | https://developer.apple.com/documentation/accessibility/axchartdescriptor | tvOS 15.0 |
| D5 | `accessibilityChartDescriptor(_:)` | https://developer.apple.com/documentation/swiftui/view/accessibilitychartdescriptor(_:) | tvOS 15.0 |
| D6 | Audio graphs (article) | https://developer.apple.com/documentation/accessibility/audio-graphs | Article, sans plateforme listée |
| D7 | `AXDataSeriesDescriptor`, `AXNumericDataAxisDescriptor`, `AXCategoricalDataAxisDescriptor` | https://developer.apple.com/documentation/accessibility/axdataseriesdescriptor ; https://developer.apple.com/documentation/accessibility/axnumericdataaxisdescriptor ; https://developer.apple.com/documentation/accessibility/axcategoricaldataaxisdescriptor | tvOS 15.0 |
| D8 | `accessibilityElement(children:)` | https://developer.apple.com/documentation/swiftui/view/accessibilityelement(children:) | tvOS 13.0 |
| D9 | `accessibilitySortPriority(_:)` | https://developer.apple.com/documentation/swiftui/view/accessibilitysortpriority(_:) | tvOS 14.0 |
| D10 | `accessibilityCustomContent(_:_:importance:)`, `AXCustomContent` | https://developer.apple.com/documentation/swiftui/view/accessibilitycustomcontent(_:_:importance:) ; https://developer.apple.com/documentation/accessibility/axcustomcontent | tvOS 16.0 ; tvOS 14.0 |
| D11 | `accessibilityRotor(_:entries:)` | https://developer.apple.com/documentation/swiftui/view/accessibilityrotor(_:entries:) | tvOS 16.0 |
| D12 | `accessibilityReduceMotion`, `colorSchemeContrast`, `accessibilityDifferentiateWithoutColor`, `accessibilityReduceTransparency`, `dynamicTypeSize` | https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityreducemotion ; https://developer.apple.com/documentation/swiftui/environmentvalues/colorschemecontrast ; https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilitydifferentiatewithoutcolor ; https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityreducetransparency ; https://developer.apple.com/documentation/swiftui/environmentvalues/dynamictypesize | tvOS 13.0 pour les quatre premiers, tvOS 15.0 pour `dynamicTypeSize` |
| D13 | Top Shelf : `TVTopShelfContentProvider`, `topShelfContentDidChange()`, `TVTopShelfSectionedContent`, `imageSize(for:)`, `TVTopShelfItemCollection`, `TVTopShelfSectionedItem`, `ImageShape`, `setImageURL(_:for:)` | https://developer.apple.com/documentation/tvservices/tvtopshelfcontentprovider ; https://developer.apple.com/documentation/tvservices/tvtopshelfcontentprovider/topshelfcontentdidchange() ; https://developer.apple.com/documentation/tvservices/tvtopshelfsectionedcontent ; https://developer.apple.com/documentation/tvservices/tvtopshelfsectionedcontent/imagesize(for:) ; https://developer.apple.com/documentation/tvservices/tvtopshelfitemcollection ; https://developer.apple.com/documentation/tvservices/tvtopshelfsectioneditem ; https://developer.apple.com/documentation/tvservices/tvtopshelfsectioneditem/imageshape-swift.enum ; https://developer.apple.com/documentation/tvservices/tvtopshelfitem/setimageurl(_:for:) | tvOS 13.0. « You may call this method either from your app or from your Top Shelf app extension. » ; « As the row scrolls horizontally through the items, the system updates the label above the items to indicate the current section. » |

| D14 | `AccessibilityNotification.Announcement` | https://developer.apple.com/documentation/accessibility/accessibilitynotification/announcement (JSON : https://developer.apple.com/tutorials/data/documentation/accessibility/accessibilitynotification/announcement.json) | tvOS 17.0. « A notification that an app posts when it needs to convey an announcement to an assistive app. » |

## Twelve Data

| N° | Page | URL | Citation utilisée |
| --- | --- | --- | --- |
| T1 | Tarifs professionnels | https://twelvedata.com/pricing-business | « This page lists the business plans: Venture, Enterprise and Enterprise+. They are licensed for commercial use, including showing the data to customers, clients, users of your app or website or the public, subject to exchange licensing. Price data for regions outside the United States needs additional approval for commercial use. Redistribution needs a separate agreement with Twelve Data. » ; Venture : « External display data access », « Real-time US stocks », « Real-time EU market data […] Available via Data add-ons. », « EOD global equities and ETFs market data » ; Enterprise : « ETFs metrics data […] holdings, weights » ; Enterprise+ : « with no visible Twelve Data attribution » |
| T2 | Conditions générales (« Last updated: November 28, 2026 ») | https://twelvedata.com/terms | Article 2.2 (e) : « Redistribute or provide external display of Data only if and as expressly authorized by a Redistribution Rights Add-On or separate written agreement with Twelve Data (including compliance with attribution requirements) » ; article 2.3 (g) : « Store or cache Data beyond permitted timeframes specified in the Documentation » ; article 2.4 : « Certain Subscription Tiers or Data Add-ons may permit limited redistribution or external display of Data, subject to additional terms, attribution requirements, exchange rules, and separate agreements. » |
| T3 | Documentation de l’API | https://twelvedata.com/docs | Existence d’un point d’accès « Market capitalization ». Son ouverture au plan Venture et le coût en crédits par symbole sont non vérifiés |

La page tarifaire (« External display data access » pour Venture) et l’article 2.2 (e) des conditions (affichage externe seulement avec un module ou un accord écrit) ne disent pas la même chose. Le texte exact de l’attribution n’apparaît nulle part. Les deux points sont à confirmer par écrit avec Twelve Data avant la sortie.

## Dépôt Bourse TV

- Couleurs : `appletv/Bourse/Palette.swift` ; accent : `Assets.xcassets/AccentColor.colorset` (`#30D158`). Date de l’en-tête : `MarketFormat.clock` dans `Models.swift`. Galerie : `GalleryView` dans `SleepView.swift`, dernier spectacle : `Library.mode`. Cible de déploiement : tvOS 17.0 (`TVOS_DEPLOYMENT_TARGET`, lu sans modification). Formats : `appletv/Bourse/FormatStore.swift`. Rythme : `Sessions.refreshInterval` dans `appletv/Bourse/Models.swift`. Spectacles existants : `SleepMode` dans `Models.swift`. Libellés : `Localizable.xcstrings` (main et PR #8, lue sans modification).
