import SwiftUI

struct AidsView: View {
    let model: AppProgress
    @State private var draft: Aid?
    @State private var pendingDelete: Aid?

    var body: some View {
        NavigationStack {
            List {
                let aids = model.progress?.aids ?? []
                let usages = model.progress?.aidUsageCounts ?? [:]
                if aids.isEmpty {
                    ContentUnavailableView {
                        Label("Noch keine Hilfsmittel", systemImage: "hand.raised")
                    } actions: {
                        Button("Erstes Hilfsmittel anlegen", action: addAid).buttonStyle(.bordered)
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
                ForEach(aids) { aid in
                    HStack {
                        Image(systemName: aid.icon.rawValue)
                            .foregroundStyle(RauchfreiDesign.accent)
                            .frame(width: 44, height: 44)
                            .background(RauchfreiDesign.softAccent, in: RoundedRectangle(cornerRadius: 8))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(aid.name).font(.headline)
                            Text("\(usages[aid.id, default: 0])× eingesetzt")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Menu {
                            Button("Bearbeiten", systemImage: "pencil") { draft = aid }
                            Button("Löschen", systemImage: "trash", role: .destructive) { pendingDelete = aid }
                        } label: {
                            Label("Aktionen für \(aid.name)", systemImage: "ellipsis.circle")
                                .labelStyle(.iconOnly)
                                .frame(minWidth: 44, minHeight: 44)
                        }
                    }
                    .listRowBackground(RauchfreiDesign.surface)
                }
            }
            .rauchfreiList()
            .navigationTitle("Hilfsmittel")
            .toolbar {
                Button(action: addAid) {
                    Label("Hilfsmittel anlegen", systemImage: "plus")
                }
            }
        }
        .sheet(item: $draft) { aid in
            AidEditor(draft: aid, onSave: save)
        }
        .confirmationDialog("Hilfsmittel löschen?", isPresented: Binding(
            get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }
        ), titleVisibility: .visible, presenting: pendingDelete) { aid in
            Button("Löschen", role: .destructive) { model.update { $0.deleteAid(aid.id) } }
        } message: { aid in
            Text("„\(aid.name)“ wird auch aus bisherigen Erfolgen entfernt. Die Erfolge und Punkte bleiben erhalten.")
        }
    }

    private func addAid() {
        draft = Aid(name: "", icon: .wind)
    }

    private func save(_ aid: Aid) -> Bool {
        model.update { progress in
            if let index = progress.aids.firstIndex(where: { $0.id == aid.id }) {
                progress.aids[index] = aid
            } else {
                progress.aids.append(aid)
            }
        }
    }
}

private struct AidEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State var draft: Aid
    @State private var saveFailed = false
    let onSave: (Aid) -> Bool

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name des Hilfsmittels", text: $draft.name)
                Picker("Symbol", selection: $draft.icon) {
                    ForEach(AidIcon.allCases) { icon in
                        Label(icon.label, systemImage: icon.rawValue).tag(icon)
                    }
                }
                .pickerStyle(.inline)
                if saveFailed { Text("Nicht gespeichert. Versuche es erneut.").foregroundStyle(.red) }
            }
            .navigationTitle("Hilfsmittel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") {
                        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        if onSave(draft) { dismiss() } else { saveFailed = true }
                    }
                    .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}