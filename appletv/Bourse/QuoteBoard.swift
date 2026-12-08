import Foundation

struct QuoteRefresh: Sendable, Equatable {
    var quotes: [Quote]
    var missing: [String]
    /// Vrai quand aucun symbole n'était à rafraîchir : l'écran garde l'état courant.
    var skipped: Bool
}

enum QuoteBoard {
    /// Fusionne un rafraîchissement réussi. N'invente jamais de prix :
    /// un symbole absent garde son dernier cours réel, ou reste sans cours.
    static func merge(symbols: [String], previous: [String: Quote], refresh: QuoteRefresh) -> [String: Quote] {
        let allowed = Set(symbols)
        if refresh.skipped {
            var next = previous.filter { allowed.contains($0.key) }
            for quote in refresh.quotes where allowed.contains(quote.symbol) {
                next[quote.symbol] = quote
            }
            return next
        }
        var fresh: [String: Quote] = [:]
        for quote in refresh.quotes {
            fresh[quote.symbol] = quote
        }
        var next: [String: Quote] = [:]
        var seen = Set<String>()
        for symbol in symbols {
            guard seen.insert(symbol).inserted else { continue }
            if let quote = fresh[symbol] {
                next[symbol] = quote
            } else if let quote = previous[symbol] {
                next[symbol] = quote
            }
        }
        return next
    }
}

enum QuoteCaption {
    /// Texte affiché à côté d'un cours. Le prix lui-même n'est jamais fabriqué ici.
    static func line(quote: Quote?, loading: Bool, offline: Bool) -> String {
        if let quote {
            let time = MarketFormat.clock(quote.receivedAt).time
            if offline {
                return String(format: L10n.text("Données de %@ · Hors ligne · Cours différés"), time)
            }
            return String(format: L10n.text("Cours de %@ · Cours différés"), time)
        }
        if loading {
            return L10n.text("Chargement des cours…")
        }
        if offline {
            return L10n.text("Hors ligne")
        }
        return L10n.text("Indisponible")
    }
}
