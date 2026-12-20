import SwiftUI

struct PrivacyView: View {
    let model: AppProgress
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        List {
            Section("Deine Daten") {
                Text("Situationen, Hilfsmittel, Erfolge, Belohnungen, Startdatum sowie Verbrauchs- und Kostenangaben bleiben auf diesem Gerät. Die App hat kein Konto und sendet keine Einträge an einen Server. Quellenlinks öffnen externe Websites ohne deine Einträge.")
                Text("Die Einträge werden nicht gesichert. Beim Gerätewechsel oder Löschen der App gehen sie verloren. Bis dahin bleiben sie gespeichert, sofern du sie nicht selbst löschst.")
            }
            Section("Gesundheit") {
                Text("Rauchfrei ist ein persönliches Tagebuch, keine medizinische Beratung oder Behandlung. Wende dich mit medizinischen Fragen an eine Fachperson.")
            }
            Section {
                Button("Alle lokalen Daten löschen", role: .destructive) { confirmReset = true }
            }
        }
        .navigationTitle("Datenschutz")
        .confirmationDialog("Alle lokalen Daten löschen?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Endgültig löschen", role: .destructive) {
                if model.reset() { dismiss() }
            }
        } message: {
            Text("Deine Einträge, Punkte und eingelösten Belohnungen werden unwiderruflich entfernt.")
        }
    }
}