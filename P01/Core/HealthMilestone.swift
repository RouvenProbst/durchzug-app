import Foundation

enum HealthMilestone: String, CaseIterable, Identifiable, Codable {
    case firstDay, senses, thirdDay, firstWeek, circulation, firstMonth, breathing, firstYear, strokeRisk

    var id: Self { self }

    static func timeline(for product: TobaccoProduct?) -> [Self] {
        allCases.filter { !$0.requiresCigaretteHistory || product?.isCombustible == true }
    }

    private var requiresCigaretteHistory: Bool {
        switch self {
        case .senses, .circulation, .breathing, .firstYear, .strokeRisk: return true
        default: return false
        }
    }

    var title: String {
        switch self {
        case .firstDay: return "1 Tag"
        case .senses: return "Geruch und Geschmack"
        case .thirdDay: return "3 Tage"
        case .firstWeek: return "1 Woche"
        case .circulation: return "Durchblutung"
        case .firstMonth: return "1 Monat"
        case .breathing: return "Leichter atmen"
        case .firstYear: return "1 Jahr"
        case .strokeRisk: return "5 Jahre"
        }
    }

    var day: Int {
        switch self {
        case .firstDay: return 1
        case .senses: return 2
        case .thirdDay: return 3
        case .firstWeek: return 7
        case .circulation: return 14
        case .firstMonth: return 30
        case .breathing: return 60
        case .firstYear: return 365
        case .strokeRisk: return 1825
        }
    }

    func isReached(after days: Int) -> Bool { days >= day }
}