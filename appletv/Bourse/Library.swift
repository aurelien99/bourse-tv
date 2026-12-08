import Foundation
import Observation

@MainActor
@Observable
final class Library {
    private(set) var symbols: [String]
    /// Dernier spectacle choisi dans la galerie, `nil` tant qu’aucun ne l’a été. Ne lance jamais rien.
    private(set) var mode: SleepMode?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if defaults.object(forKey: Keys.symbols) == nil {
            symbols = Symbols.defaults
            defaults.set(Symbols.defaults, forKey: Keys.symbols)
        } else {
            let stored = defaults.stringArray(forKey: Keys.symbols) ?? []
            symbols = Self.sanitize(stored)
        }
        let storedMode = defaults.string(forKey: Keys.mode)
        mode = storedMode.flatMap(SleepMode.init(rawValue:))
        if storedMode != nil, mode == nil {
            // Mode retiré de l’app : la valeur est effacée, l’accueil reste le premier écran.
            defaults.removeObject(forKey: Keys.mode)
        }
    }

    func add(_ symbol: String) {
        let symbol = symbol.uppercased()
        guard Symbols.isValid(symbol), !symbols.contains(symbol), symbols.count < Symbols.maximum else { return }
        symbols.append(symbol)
        save()
    }

    func remove(_ symbol: String) {
        symbols.removeAll { $0 == symbol }
        save()
    }

    func move(_ symbol: String, by offset: Int) {
        guard offset != 0, let index = symbols.firstIndex(of: symbol) else { return }
        let target = index + offset
        guard symbols.indices.contains(target) else { return }
        symbols.remove(at: index)
        symbols.insert(symbol, at: target)
        save()
    }

    func select(_ mode: SleepMode) {
        self.mode = mode
        defaults.set(mode.rawValue, forKey: Keys.mode)
    }

    private func save() {
        defaults.set(symbols, forKey: Keys.symbols)
    }

    private static func sanitize(_ stored: [String]) -> [String] {
        stored.filter(Symbols.isValid).reduce(into: [String]()) { result, symbol in
            if !result.contains(symbol), result.count < Symbols.maximum { result.append(symbol) }
        }
    }

    private enum Keys {
        static let symbols = "bourse-tv-favorites"
        static let mode = "bourse-tv-mode"
    }
}
