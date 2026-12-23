import SwiftUI

struct AidsView: View {
    let model: AppProgress
    @State private var editMode: EditMode = .inactive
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
                    VStack(spacing: 8) {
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
                                Button("Löschen", systemImage: "trash", role: .destructive) {
                                    withAnimation(.snappy) { pendingDelete = aid }
                                }
                            } label: {
                                Label("Aktionen für \(aid.name)", systemImage: "ellipsis.circle")
                                    .labelStyle(.iconOnly)
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                        }
                        if pendingDelete?.id == aid.id {
                            HStack(spacing: RauchfreiDesign.iconGap) {
                                Text("Wirklich löschen?").font(.subheadline.weight(.semibold))
                                Spacer()
                                Button("Behalten") { withAnimation(.snappy) { pendingDelete = nil } }
                                Button("Löschen", role: .destructive) {
                                    if model.update({ $0.deleteAid(aid.id) }) { pendingDelete = nil }
                                }
                            }
                            .padding(.leading, 56)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .listRowBackground(RauchfreiDesign.surface)
                }
                .onMove { source, destination in
                    model.update { $0.moveAids(from: source, to: destination) }
                }
            }
            .rauchfreiList()
            .environment(\.editMode, $editMode)
            .navigationTitle("Hilfsmittel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.snappy) {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    } label: {
                        Label(editMode == .active ? "Fertig" : "Sortieren",
                              systemImage: editMode == .active ? "checkmark" : "arrow.up.arrow.down")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: addAid) {
                        Label("Hilfsmittel anlegen", systemImage: "plus")
                    }
                }
            }
        }
        .sheet(item: $draft) { aid in
            AidEditor(draft: aid, onSave: save)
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