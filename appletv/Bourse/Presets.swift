import Foundation

struct PresetEntry: Identifiable, Hashable, Sendable {
    var symbol: String
    var name: String
    var id: String { symbol }
}

struct PresetList: Identifiable, Sendable {
    var id: String
    var title: String
    var note: String
    var entries: [PresetEntry]
}

enum Presets {
    // Indices : symboles Yahoo vérifiés le 28 novembre 2026 via
    // query1.finance.yahoo.com/v7/finance/spark (chacun a renvoyé un INDEX).
    static let indices = PresetList(
        id: "indices",
        title: "Indices majeurs",
        note: "Symboles Yahoo vérifiés le 28 novembre 2026.",
        entries: [
            PresetEntry(symbol: "^FCHI", name: "CAC 40"),
            PresetEntry(symbol: "^GSPC", name: "S&P 500"),
            PresetEntry(symbol: "^DJI", name: "Dow Jones"),
            PresetEntry(symbol: "^IXIC", name: "Nasdaq"),
            PresetEntry(symbol: "^STOXX50E", name: "EURO STOXX 50"),
            PresetEntry(symbol: "^GDAXI", name: "DAX"),
            PresetEntry(symbol: "^FTSE", name: "FTSE 100"),
            PresetEntry(symbol: "^IBEX", name: "IBEX 35"),
            PresetEntry(symbol: "^N225", name: "Nikkei 225"),
            PresetEntry(symbol: "^HSI", name: "Hang Seng"),
        ]
    )

    // US Tech : symboles Yahoo vérifiés le 28 novembre 2026 (EQUITY).
    static let usTech = PresetList(
        id: "us-tech",
        title: "US Tech",
        note: "Symboles Yahoo vérifiés le 28 novembre 2026.",
        entries: [
            PresetEntry(symbol: "AAPL", name: "Apple"),
            PresetEntry(symbol: "MSFT", name: "Microsoft"),
            PresetEntry(symbol: "NVDA", name: "NVIDIA"),
            PresetEntry(symbol: "AMZN", name: "Amazon"),
            PresetEntry(symbol: "GOOGL", name: "Alphabet"),
            PresetEntry(symbol: "META", name: "Meta"),
            PresetEntry(symbol: "AVGO", name: "Broadcom"),
            PresetEntry(symbol: "TSLA", name: "Tesla"),
            PresetEntry(symbol: "AMD", name: "AMD"),
            PresetEntry(symbol: "NFLX", name: "Netflix"),
        ]
    )

    // Composition du CAC 40 consultée le 28 novembre 2026. Les 40 sociétés concordent entre :
    // - Wikipédia, « CAC 40 », section Composition, mise à jour trimestrielle effective décembre 2025
    //   (page lue le 28 novembre 2026) : https://en.wikipedia.org/wiki/CAC_40
    // - bnains.org, composition au 27 novembre 2026 :
    //   https://www.bnains.org/archives/histocac/compocac.php
    // - whichindex.com, membres au 24 novembre 2026 : https://whichindex.com/indexes/cac-40/
    // Chaque symbole a été interrogé le 28 novembre 2026 sur
    // query1.finance.yahoo.com/v7/finance/spark et a renvoyé une action.
    // Exception vérifiée : MT.PA est un fonds sans cours. L’action ArcelorMittal est MT.AS (Amsterdam).
    static let cac40 = PresetList(
        id: "cac40",
        title: "CAC 40",
        note: "Composition au 28 novembre 2026. ArcelorMittal est coté à Amsterdam.",
        entries: [
            PresetEntry(symbol: "AC.PA", name: "Accor"),
            PresetEntry(symbol: "AI.PA", name: "Air Liquide"),
            PresetEntry(symbol: "AIR.PA", name: "Airbus"),
            PresetEntry(symbol: "MT.AS", name: "ArcelorMittal"),
            PresetEntry(symbol: "CS.PA", name: "AXA"),
            PresetEntry(symbol: "BNP.PA", name: "BNP Paribas"),
            PresetEntry(symbol: "EN.PA", name: "Bouygues"),
            PresetEntry(symbol: "BVI.PA", name: "Bureau Veritas"),
            PresetEntry(symbol: "CAP.PA", name: "Capgemini"),
            PresetEntry(symbol: "CA.PA", name: "Carrefour"),
            PresetEntry(symbol: "ACA.PA", name: "Crédit Agricole"),
            PresetEntry(symbol: "BN.PA", name: "Danone"),
            PresetEntry(symbol: "DSY.PA", name: "Dassault Systèmes"),
            PresetEntry(symbol: "FGR.PA", name: "Eiffage"),
            PresetEntry(symbol: "ENGI.PA", name: "Engie"),
            PresetEntry(symbol: "EL.PA", name: "EssilorLuxottica"),
            PresetEntry(symbol: "ERF.PA", name: "Eurofins Scientific"),
            PresetEntry(symbol: "ENX.PA", name: "Euronext"),
            PresetEntry(symbol: "RMS.PA", name: "Hermès"),
            PresetEntry(symbol: "KER.PA", name: "Kering"),
            PresetEntry(symbol: "OR.PA", name: "L’Oréal"),
            PresetEntry(symbol: "LR.PA", name: "Legrand"),
            PresetEntry(symbol: "MC.PA", name: "LVMH"),
            PresetEntry(symbol: "ML.PA", name: "Michelin"),
            PresetEntry(symbol: "ORA.PA", name: "Orange"),
            PresetEntry(symbol: "RI.PA", name: "Pernod Ricard"),
            PresetEntry(symbol: "PUB.PA", name: "Publicis"),
            PresetEntry(symbol: "RNO.PA", name: "Renault"),
            PresetEntry(symbol: "SAF.PA", name: "Safran"),
            PresetEntry(symbol: "SGO.PA", name: "Saint-Gobain"),
            PresetEntry(symbol: "SAN.PA", name: "Sanofi"),
            PresetEntry(symbol: "SU.PA", name: "Schneider Electric"),
            PresetEntry(symbol: "GLE.PA", name: "Société Générale"),
            PresetEntry(symbol: "STLAP.PA", name: "Stellantis"),
            PresetEntry(symbol: "STMPA.PA", name: "STMicroelectronics"),
            PresetEntry(symbol: "HO.PA", name: "Thales"),
            PresetEntry(symbol: "TTE.PA", name: "TotalEnergies"),
            PresetEntry(symbol: "URW.PA", name: "Unibail-Rodamco-Westfield"),
            PresetEntry(symbol: "VIE.PA", name: "Veolia"),
            PresetEntry(symbol: "DG.PA", name: "Vinci"),
        ]
    )

    static let all = [indices, cac40, usTech]
}
