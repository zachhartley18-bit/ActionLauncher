import SwiftUI

private let highlight = Color.white.opacity(0.22)
private let alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".map { String($0) }

struct LauncherView: View {
    @ObservedObject var model: LauncherModel
    @State private var letter = ""
    @State private var selected: Int?

    // Keys and defaults match Settings.bundle/Root.plist.
    @AppStorage("barHeight") private var barHeight = 520.0
    @AppStorage("barWidth") private var barWidth = 28.0
    @AppStorage("tint") private var tint = 0.75
    @AppStorage("blur") private var blur = 18.0
    @AppStorage("allLetters") private var allLetters = true
    @AppStorage("leftSide") private var leftSide = false
    @AppStorage("haptics") private var haptics = true

    private var panel: Color { Color.black.opacity(tint) }

    // Thin dark edge plus a faint inner highlight for depth.
    private func edge() -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8).stroke(Color.black.opacity(0.9), lineWidth: 1.5)
            RoundedRectangle(cornerRadius: 8).strokeBorder(Color.white.opacity(0.08), lineWidth: 0.5)
        }
        .allowsHitTesting(false)
    }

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
            } else {
                // Stock background, used when no screenshot is passed in.
                LinearGradient(
                    colors: [Color(red: 0.10, green: 0.14, blue: 0.20),
                             Color(red: 0.02, green: 0.03, blue: 0.05)],
                    startPoint: .top, endPoint: .bottom)
            }
            Color.black.opacity(0.25)
        }
    }

    private var list: some View {
        let all = apps
        // Rows shrink instead of running off the screen.
        let height = min(44, 700 / CGFloat(max(all.count, 1)))
        // Panel is only as wide as the longest name in this letter.
        let font = UIFont.systemFont(ofSize: height / 2)
        let widest = all.map { ($0.name as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        let width = min(ceil(widest) + 20, 340)
        return VStack(spacing: 0) {
            ForEach(Array(all.enumerated()), id: \.element.id) { index, item in
                row(item, height: height, active: selected == index)
                    .overlay(alignment: .bottom) {
                        if index < all.count - 1 {
                            Rectangle().fill(Color.black.opacity(0.9)).frame(height: 4)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { model.open(item) }
            }
        }
        .frame(width: width)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let index = rowIndex(value.location, height: height, count: all.count, width: width)
                    if index != selected {
                        selected = index
                        if index != nil { tick() }
                    }
                }
                .onEnded { value in
                    if let index = rowIndex(value.location, height: height, count: all.count, width: width) {
                        model.open(all[index])
                    }
                    selected = nil
                }
        )
        .padding(9)
        .background(panel, in: RoundedRectangle(cornerRadius: 8))
        .overlay(edge())
        .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
    }

    private func rowIndex(_ point: CGPoint, height: CGFloat, count: Int, width: CGFloat) -> Int? {
        guard point.x >= 0, point.x <= width, point.y >= 0 else { return nil }
        let index = Int(point.y / height)
        return index < count ? index : nil
    }

    private func row(_ item: LaunchItem, height: CGFloat, active: Bool) -> some View {
        HStack {
            Text(item.name).font(.system(size: height / 2)).lineLimit(1)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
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
                    .background {
                        if value == current {
                            RoundedRectangle(cornerRadius: 5).fill(highlight)
                                .padding(.horizontal, 3)
                        }
                    }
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
        .overlay(edge())
        .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
    }

    private func tick() {
        if haptics { UISelectionFeedbackGenerator().selectionChanged() }
    }
}
