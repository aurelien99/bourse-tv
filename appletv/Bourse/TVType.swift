import Foundation

/// Taille de texte tvOS : plancher 23 pt (HIG), puis un facteur de Dynamic Type.
enum TVTypeScale {
    static func points(_ base: Double, factor: Double) -> Double {
        max(23, (base * factor).rounded())
    }

    /// Facteurs bornés pour que l’écran 10 pieds reste lisible sans tout faire déborder.
    static func factor(level: Int) -> Double {
        switch level {
        case 0: return 0.82
        case 1: return 0.88
        case 2: return 0.94
        case 3: return 1
        case 4: return 1.12
        case 5: return 1.23
        default: return 1.35
        }
    }
}
