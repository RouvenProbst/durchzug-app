import Foundation

enum HealthMilestone: CaseIterable, Identifiable {
    case firstDay, thirdDay, firstWeek, circulation, firstMonth, breathing, firstYear

    var id: Self { self }

    static func timeline(for product: TobaccoProduct?) -> [Self] {
        allCases.filter { !$0.requiresCigaretteHistory || product?.isCombustible == true }
    }

    private var requiresCigaretteHistory: Bool {
        switch self {
        case .circulation, .breathing, .firstYear: return true
        default: return false
        }
    }

    var day: Int {
        switch self {
        case .firstDay: return 1
        case .thirdDay: return 3
        case .firstWeek: return 7
        case .circulation: return 14
        case .firstMonth: return 30
        case .breathing: return 60
        case .firstYear: return 365
        }
    }

    func isReached(after days: Int) -> Bool { days >= day }
}