import SwiftUI

struct SetupView: View {
    @ObservedObject var model: LauncherModel
    @State private var editing: LaunchItem?

    var body: some View {
        NavigationStack {
            List {
                Section("Apps") {
                    ForEach(model.sorted) { item in
                        Button(item.name) { editing = item }
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { model.sorted[$0].id }
                        model.items.removeAll { ids.contains($0.id) }
                    }
                }
                Section {
                    Button("Show launcher") { model.present(nil) }
                } footer: {
                    Text("Names must match the apps exactly. Bar size and appearance are in Settings > Apps > Launcher.")
                }
            }
            .navigationTitle("Launcher")
            .toolbar {
                Button("Add app", systemImage: "plus") {
                    editing = LaunchItem(name: "", link: "")
                }
            }
            .sheet(item: $editing) { item in
                EditView(item: item) { saved in
                    if let i = model.items.firstIndex(where: { $0.id == saved.id }) {
                        model.items[i] = saved
                    } else {
                        model.items.append(saved)
                    }
                }
            }
        }
    }
}

struct EditView: View {
    @Environment(\.dismiss) private var dismiss
    @State var item: LaunchItem
    let onSave: (LaunchItem) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("App name", text: $item.name)
                    .autocorrectionDisabled()
            }
            .navigationTitle("App")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if !item.name.isEmpty {
                            onSave(item)
                            dismiss()
                        }
                    }
                }
            }
        }
    }
}
