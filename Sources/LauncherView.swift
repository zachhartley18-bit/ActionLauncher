import SwiftUI

private let highlight = Color.white.opacity(0.22)
private let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".map { String($0) }

struct LauncherView: View {
    @ObservedObject var model: LauncherModel
    @State private var letter = ""
    @State private var selected: Int?

    // Keys and defaults match Settings.bundle/Root.plist.
    @AppStorage("barHeight") private var barHeight = 520.0
    @AppStorage("barWidth") private var barWidth = 46.0
    @AppStorage("tint") private var tint = 0.85
    @AppStorage("blur") private var blur = 18.0
    @AppStorage("allLetters") private var allLetters = true
    @AppStorage("leftSide") private var leftSide = false
    @AppStorage("haptics") private var haptics = true

    private var panel: Color { Color.black.opacity(tint) }

    private var keys: [String] {
        var seen = Set<String>()
        let used = model.sorted.map(\.letter).filter { seen.insert($0).inserted }
        guard allLetters else { return used }
        return used.filter { !alphabet.contains($0) } + alphabet
    }

    // Starts on the first letter that has an app.
    private var current: String {
        keys.contains(letter) ? letter : (model.sorted.first?.letter ?? "")
    }

    private var apps: [LaunchItem] {
        model.sorted.filter { $0.letter == current }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: leftSide ? .bottomLeading : .bottomTrailing) {
                backdrop(size: geo.size)
                    .contentShape(Rectangle())
                    .onTapGesture { model.cancel() }
                    .onLongPressGesture { model.showSetup() }
                    .accessibilityLabel("Close launcher")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction(named: "Edit apps") { model.showSetup() }

                if !apps.isEmpty {
                    list
                        .padding(leftSide ? .leading : .trailing, barWidth + 44)
                        .padding(.bottom, 126)
                }
                bar
                    .padding(leftSide ? .leading : .trailing, 22)
                    .padding(.bottom, 126)
            }
        }
        .ignoresSafeArea()
        .statusBarHidden()
        .preferredColorScheme(.dark)
    }

    private func backdrop(size: CGSize) -> some View {
        ZStack {
            Color.black
            if let image = model.background {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size.width, height: size.height)
                    .blur(radius: blur, opaque: true)
                    .clipped()
            }
            Color.black.opacity(0.25)
        }
    }

    private var list: some View {
        let all = apps
        // Rows shrink instead of running off the screen.
        let height = min(44, 700 / CGFloat(max(all.count, 1)))
        return VStack(spacing: 0) {
            ForEach(Array(all.enumerated()), id: \.element.id) { index, item in
                row(item, height: height, active: selected == index)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { model.open(item) }
            }
        }
        .frame(width: 268)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let index = rowIndex(value.location, height: height, count: all.count)
                    if index != selected {
                        selected = index
                        if index != nil { tick() }
                    }
                }
                .onEnded { value in
                    if let index = rowIndex(value.location, height: height, count: all.count) {
                        model.open(all[index])
                    }
                    selected = nil
                }
        )
        .padding(.horizontal, 4)
        .padding(.vertical, 6)
        .background(panel, in: RoundedRectangle(cornerRadius: 8))
    }

    private func rowIndex(_ point: CGPoint, height: CGFloat, count: Int) -> Int? {
        guard point.x >= 0, point.x <= 268, point.y >= 0 else { return nil }
        let index = Int(point.y / height)
        return index < count ? index : nil
    }

    private func row(_ item: LaunchItem, height: CGFloat, active: Bool) -> some View {
        HStack {
            Text(item.name).font(.system(size: height / 2)).lineLimit(1)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .frame(height: height)
        .background(active ? highlight : .clear, in: RoundedRectangle(cornerRadius: 5))
    }

    private var bar: some View {
        let all = keys
        // The chosen bar height is shared between the letters.
        let height = CGFloat(barHeight) / CGFloat(max(all.count, 1))
        let fontSize = max(8, min(20, height - 3, CGFloat(barWidth) - 12))
        return VStack(spacing: 0) {
            ForEach(all, id: \.self) { value in
                Text(value)
                    .font(.system(size: fontSize))
                    .foregroundStyle(.white)
                    .frame(width: barWidth, height: height)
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
                    selected = nil
                    tick()
                }
            }
        )
        .padding(.vertical, 6)
        .background(panel, in: RoundedRectangle(cornerRadius: 8))
    }

    private func tick() {
        if haptics { UISelectionFeedbackGenerator().selectionChanged() }
    }
}
