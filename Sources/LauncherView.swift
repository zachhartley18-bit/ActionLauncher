import SwiftUI

private let rowHeight: CGFloat = 44
private let letterHeight: CGFloat = 26
private let maxRows = 16
private let panel = Color(red: 0.11, green: 0.11, blue: 0.12).opacity(0.96)
private let highlight = Color(red: 0.29, green: 0.30, blue: 0.32)

struct LauncherView: View {
    @ObservedObject var model: LauncherModel
    @State private var letter = ""
    @State private var selected: Int?
    private let haptic = UISelectionFeedbackGenerator()

    private var letters: [String] {
        var seen = Set<String>()
        return model.sorted.map(\.letter).filter { seen.insert($0).inserted }
    }

    private var current: String { letters.contains(letter) ? letter : (letters.first ?? "") }

    private var visible: [LaunchItem] {
        Array(model.sorted.filter { $0.letter == current }.prefix(maxRows))
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            backdrop
                .contentShape(Rectangle())
                .onTapGesture { model.goHome() }
                .onLongPressGesture { model.showSetup() }
                .accessibilityAction(named: "Edit apps") { model.showSetup() }
                .accessibilityLabel("Close launcher")
                .accessibilityAddTraits(.isButton)

            list.padding(.trailing, 90).padding(.bottom, 126)
            rail.padding(.trailing, 22).padding(.bottom, 126)
        }
        .ignoresSafeArea()
        .statusBarHidden()
        .preferredColorScheme(.dark)
    }

    private var backdrop: some View {
        GeometryReader { geo in
            ZStack {
                Color.black
                if let image = model.background {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .blur(radius: 18, opaque: true)
                        .clipped()
                }
                Color.black.opacity(0.25)
            }
        }
    }

    private var list: some View {
        let rows = visible
        return VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, item in
                row(item, active: selected == index)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { model.open(item) }
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let index = rowIndex(value.location, count: rows.count)
                    if index != selected {
                        selected = index
                        if index != nil { haptic.selectionChanged() }
                    }
                }
                .onEnded { value in
                    if let index = rowIndex(value.location, count: rows.count) {
                        model.open(rows[index])
                    }
                    selected = nil
                }
        )
        .padding(.horizontal, 4)
        .padding(.vertical, 6)
        .frame(width: 276)
        .background(panel, in: RoundedRectangle(cornerRadius: 8))
    }

    private func rowIndex(_ point: CGPoint, count: Int) -> Int? {
        guard point.x >= 0, point.x <= 268, point.y >= 0 else { return nil }
        let index = Int(point.y / rowHeight)
        return index < count ? index : nil
    }

    private func row(_ item: LaunchItem, active: Bool) -> some View {
        HStack(spacing: 14) {
            Group {
                if let data = item.icon, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Text(item.letter).frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.gray.opacity(0.5))
                }
            }
            .frame(width: 34, height: 34)
            .clipShape(RoundedRectangle(cornerRadius: 8))

            Text(item.name).font(.system(size: 22)).lineLimit(1)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .frame(height: rowHeight)
        .background(active ? highlight : .clear, in: RoundedRectangle(cornerRadius: 5))
    }

    private var rail: some View {
        let all = letters
        // Shrinks rows if there are many different first characters.
        let height = min(letterHeight, 700 / CGFloat(max(all.count, 1)))
        return VStack(spacing: 0) {
            ForEach(all, id: \.self) { value in
                Text(value)
                    .font(.system(size: min(20, height - 4)))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: height)
                    .background(value == current ? highlight : .clear)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { letter = value }
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0).onChanged { value in
                guard !all.isEmpty else { return }
                let index = max(0, min(all.count - 1, Int(value.location.y / height)))
                if all[index] != current {
                    letter = all[index]
                    haptic.selectionChanged()
                }
            }
        )
        .padding(.vertical, 6)
        .background(panel, in: RoundedRectangle(cornerRadius: 8))
    }
}
