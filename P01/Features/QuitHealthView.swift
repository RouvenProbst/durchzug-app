import SwiftUI

struct QuitHealthView: View {
    let model: AppProgress

    private static let who = URL(string: "https://www.who.int/news-room/questions-and-answers/item/tobacco-health-benefits-of-smoking-cessation")!
    private static let report = URL(string: "https://www.hhs.gov/sites/default/files/2020-cessation-sgr-full-report.pdf")!
    private static let cohort = URL(string: "https://doi.org/10.1001/jama.2019.10298")!
    private static let withdrawal = URL(string: "https://www.cancer.gov/about-cancer/causes-prevention/risk/tobacco/withdrawal-fact-sheet")!
    private static let review = URL(string: "https://doi.org/10.1080/14622200701188919")!
    private static let vaping = URL(string: "https://www.cdc.gov/tobacco/e-cigarettes/quitting.html")!
    private static let nhs = URL(string: "https://www.nhs.uk/better-health/quit-smoking/#after-quit")!
    private static let cancerSociety = URL(string: "https://www.cancer.org/cancer/risk-prevention/tobacco/benefits-of-quitting-smoking-over-time.html")!

    var body: some View {
        TimelineView(.everyMinute) { clock in
            if let progress = model.progress {
                timeline(progress, now: max(clock.date, Date.now))
            }
        }
        .navigationTitle("Mein Körper")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func timeline(_ progress: QuitProgress, now: Date) -> some View {
        let days = progress.daysRauchfrei(at: now)
        let product = progress.consumption?.product
        let milestones = HealthMilestone.timeline(for: product)
        return List {
            Section("Deine rauchfreie Zeit") {
                LabeledContent("Volle Kalendertage", value: "\(days)")
                LabeledContent("Früherer Konsum", value: product?.label ?? "Nicht angegeben")
                if progress.streakStartedAt == nil { Text("Noch kein Startdatum festgelegt.") }
                Text("Ein Haken markiert nur die erreichte Zeit. Die App misst keine Erholung. Die Angaben zum Entzug gelten, wenn die Nikotinzufuhr endet oder deutlich sinkt.")
            }
            Section("Erste Woche") {
                ForEach(milestones.filter { $0.day <= 7 }) { goalRow($0, days: days, product: product) }
            }
            Section("Wochen und Monate") {
                ForEach(milestones.filter { (8...364).contains($0.day) }) { goalRow($0, days: days, product: product) }
            }
            if milestones.contains(.firstYear) {
                Section("Langfristig") {
                    ForEach(milestones.filter { $0.day >= 365 }) { goalRow($0, days: days, product: product) }
                }
            } else {
                Section("Lunge und Kreislauf") {
                    Text(product == nil
                         ? "Ohne Angabe zur Konsumart zeigt die App nur allgemeine Entzugsziele."
                         : "Die Zeitleiste nach dem Zigarettenstopp lässt sich nicht auf dieses Produkt übertragen. Es gibt hier keine verlässliche Tagesfrist, nach der sich Lunge oder Kreislauf erholt haben.")
                }
            }
            Section("Quellen") {
                if product == .vape {
                    Link("CDC: Mit dem Dampfen aufhören", destination: Self.vaping)
                }
                Link("National Cancer Institute: Nikotinentzug", destination: Self.withdrawal)
                Link("Hughes (2007): Übersicht zum Entzugsverlauf", destination: Self.review)
                if product?.isCombustible == true {
                    Link("WHO: Gesundheit nach dem Rauchstopp", destination: Self.who)
                    Link("NHS: Veränderungen nach dem Rauchstopp", destination: Self.nhs)
                    Link("American Cancer Society: Langzeitverlauf", destination: Self.cancerSociety)
                    Link("Surgeon General (2020): Evidenzbericht", destination: Self.report)
                    Link("Duncan et al. (2019): Langzeitstudie", destination: Self.cohort)
                }
            }
            Section("Wann Hilfe sinnvoll ist") {
                Text("Starke, zunehmende oder anhaltende Beschwerden bitte medizinisch abklären lassen. Bei akuter Atemnot oder starken Brustschmerzen in Deutschland 112 wählen.")
            }
        }
        .rauchfreiList()
    }

    private func goalRow(_ goal: HealthMilestone, days: Int, product: TobaccoProduct?) -> some View {
        let reached = goal.isReached(after: days)
        let (title, detail) = evidence(for: goal, product: product)
        return HStack(alignment: .top, spacing: RauchfreiDesign.iconGap) {
            Image(systemName: reached ? "checkmark.circle.fill" : "circle.dotted")
                .foregroundStyle(reached ? RauchfreiDesign.accent : Color.secondary)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(reached ? "Tag \(goal.day) · Zeitmarke erreicht" : "Tag \(goal.day)")
                    .font(.subheadline.weight(.semibold))
                Text(title).font(.headline)
                Text(detail).foregroundStyle(.secondary)
            }
        }
        .padding(RauchfreiDesign.iconGap)
        .progressSurface(Double(days) / Double(goal.day))
        .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private func evidence(for goal: HealthMilestone, product: TobaccoProduct?) -> (String, String) {
        switch goal {
        case .firstDay:
            if product?.isCombustible == true {
                return ("Weniger Kohlenmonoxid", "Nach dem Zigarettenstopp beginnt der Puls zu sinken. Der Kohlenmonoxidspiegel fällt, sodass das Blut wieder besser Sauerstoff transportieren kann. (WHO)")
            }
            if product == .vape {
                return ("Erster Tag ohne Dampfen", "Beim Absetzen nikotinhaltiger E-Zigaretten kann Nikotinentzug auftreten. Die Angaben zum Verlauf beruhen vor allem auf Forschung zum Tabakentzug. (CDC, NCI)")
            }
            return (product == .sticks ? "Erster Tag ohne Tabaksticks" : "Erster Tag nach dem Stopp",
                    "Verlangen, Unruhe und Konzentrationsprobleme können früh auftreten, wenn weniger Nikotin aufgenommen wird. (NCI)")
        case .senses:
            return ("Geruch und Geschmack", "Nach ungefähr zwei Tagen ohne Zigaretten können sich Geruchs- und Geschmackssinn verbessern. Der Zeitpunkt ist individuell. (NHS)")
        case .thirdDay:
            return ("Die ersten intensiven Tage", "Beim Tabakentzug sind Beschwerden oft in den ersten drei Tagen besonders stark. Reizbarkeit, Unruhe und Schlafprobleme sind möglich. (NCI)")
        case .firstWeek:
            return ("Eine Woche geschafft", "Beim Tabakentzug ist die erste Woche häufig die schwierigste. Einzelne Symptome können auch danach noch anhalten. (NCI, Hughes)")
        case .circulation:
            return ("Durchblutung und Lungenfunktion", "Die WHO nennt zwei bis zwölf Wochen als typische Spanne für Verbesserungen nach dem Zigarettenstopp. Tag 14 markiert den Beginn dieser Spanne. (WHO)")
        case .firstMonth:
            return ("Entzug lässt oft nach", "Viele Beschwerden nach dem Tabakstopp lassen in zwei bis vier Wochen nach. Suchtverlangen kann durch vertraute Auslöser auch später zurückkommen. (Hughes, NCI)")
        case .breathing:
            return ("Husten und Kurzatmigkeit", "Beide Beschwerden können in den ersten Monaten nachlassen. Die WHO nennt einen bis neun Monate; Tag 60 liegt in diesem Fenster und ist kein Heilungszeitpunkt. (WHO)")
        case .firstYear:
            return ("Langfristiger Schutz", "Mit der Zeit sinkt gegenüber dem Weiterrauchen das Risiko für Herz-Kreislauf-Erkrankungen und mehrere Krebsarten. Das Risiko kann gegenüber Menschen, die nie geraucht haben, noch über Jahre erhöht bleiben. (Surgeon General, Duncan et al.)")
        case .strokeRisk:
            return ("Schlaganfallrisiko", "Die American Cancer Society beschreibt ein sinkendes Schlaganfallrisiko in den Jahren nach dem Zigarettenstopp, unter anderem im Zeitraum von fünf bis zehn Jahren. Die Zeitmarke steht für den Beginn dieses Fensters, nicht für einen individuellen Risikowert.")
        }
    }
}