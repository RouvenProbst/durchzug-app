import Foundation

struct LevelProgress: Equatable {
    let level: Int
    let earned: Int
    let required: Int

    init(points: Int) {
        let points = max(0, points)
        if points >= 360 {
            let remaining = points - 360
            (level, earned, required) = (16 + remaining / 40, remaining % 40, 40)
            return
        }
        var remaining = points
        var cost = 10
        while remaining >= cost {
            remaining -= cost
            cost += 2
        }
        (level, earned, required) = (1 + (cost - 10) / 2, remaining, cost)
    }
}

enum TobaccoProduct: String, Codable, CaseIterable, Identifiable {
    case cigarettes, rolled, sticks, vape

    var id: Self { self }

    var label: String {
        switch self {
        case .cigarettes: return "Fertige Zigaretten"
        case .rolled: return "Selbstgedrehte Zigaretten"
        case .sticks: return "Tabaksticks (Tabakerhitzer)"
        case .vape: return "E-Zigarette (z. B. Elfbar)"
        }
    }

    var dailyLabel: String {
        switch self {
        case .cigarettes, .rolled: return "Zigaretten pro Tag"
        case .sticks: return "Sticks pro Tag"
        case .vape: return "Geräte oder Pods pro Tag"
        }
    }

    var purchaseLabel: String {
        switch self {
        case .cigarettes: return "Zigaretten pro Packung"
        case .rolled: return "Zigaretten pro Tabakbeutel"
        case .sticks: return "Sticks pro Packung"
        case .vape: return "Geräte oder Pods pro Kauf"
        }
    }

    var priceLabel: String {
        switch self {
        case .cigarettes, .sticks: return "Kosten pro Packung (€)"
        case .rolled: return "Kosten für Tabak, Filter und Papers (€)"
        case .vape: return "Kosten für Geräte oder Pods pro Kauf (€)"
        }
    }

    var isCombustible: Bool { self == .cigarettes || self == .rolled }
}

struct FormerConsumption: Codable, Equatable {
    let product: TobaccoProduct
    let unitsPerDay: Decimal
    let unitsPerPurchase: Int?
    let purchasePrice: Decimal?

    var isValid: Bool {
        guard unitsPerDay > 0, unitsPerDay <= 1_000 else { return false }
        switch (unitsPerPurchase, purchasePrice) {
        case (nil, nil): return true
        case let (units?, price?): return (1...100_000).contains(units) && price > 0 && price <= 100_000
        default: return false
        }
    }

    func estimatedSavings(after days: Int) -> Decimal? {
        guard isValid, let unitsPerPurchase, let purchasePrice else { return nil }
        return Decimal(max(0, days)) * unitsPerDay * purchasePrice / Decimal(unitsPerPurchase)
    }
}