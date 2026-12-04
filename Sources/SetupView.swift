import SwiftUI
import PhotosUI

struct SetupView: View {
    @ObservedObject var model: LauncherModel
    @AppStorage("useShortcutHome") private var useShortcutHome = false
    @State private var editing: LaunchItem?

    var body: some View {
        NavigationStack {
            List {
                Section("Apps") {
                    ForEach(model.sorted) { item in
                        Button {
                            editing = item
                        } label: {
                            VStack(alignment: .leading) {
                                Text(item.name)
                                Text(item.link).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { offsets in
                        let ids = offsets.map { model.sorted[$0].id }
                        model.items.removeAll { ids.contains($0.id) }
                    }
                }
                Section {
                    Toggle("Go home using a shortcut", isOn: $useShortcutHome)
                    Button("Preview launcher") { model.present(nil) }
                } footer: {
                    Text("The shortcut must be named Go Home and contain Go to Home Screen.")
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
    @State private var photo: PhotosPickerItem?
    let onSave: (LaunchItem) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $item.name)
                TextField("URL scheme, such as maps://", text: $item.link)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                PhotosPicker(item.icon == nil ? "Choose icon" : "Change icon",
                             selection: $photo, matching: .images)
            }
            .navigationTitle("App")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if !item.name.isEmpty, URL(string: item.link) != nil {
                            onSave(item)
                            dismiss()
                        }
                    }
                }
            }
            .onChange(of: photo) { _, new in
                Task {
                    if let data = try? await new?.loadTransferable(type: Data.self),
                       let small = UIImage(data: data)?
                           .preparingThumbnail(of: CGSize(width: 102, height: 102)) {
                        item.icon = small.pngData()
                    }
                }
            }
        }
    }
}
