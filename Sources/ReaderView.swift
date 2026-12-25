import SwiftUI
import UIKit

struct ReaderView: View {
    @AppStorage("seenGuide") private var seenGuide = false
    @AppStorage("nusach") private var nusachRaw = Nusach.ashkenaz.rawValue
    @AppStorage("textScale") private var textScale = 1.0
    @AppStorage("dim") private var dim = 0.0
    @AppStorage("warm") private var warm = false
    @AppStorage("rubrics") private var rubrics = true
    @AppStorage("keepAwake") private var keepAwake = true
    @Environment(\.scenePhase) private var scenePhase
    @ScaledMetric(relativeTo: .body) private var baseSize: CGFloat = 22

    @State private var progress = 0.0
    @State private var counts: [Int: Int] = [:]
    @State private var openFolds: Set<String> = []
    @State private var sheet: Panel?
    @State private var round = 0
    @State private var sleeper: Task<Void, Never>?

    private var nusach: Nusach { Nusach(rawValue: nusachRaw) ?? .ashkenaz }
    private var ink: Color { warm ? .warm : .silver }
    private var size: CGFloat { baseSize * textScale }

    var body: some View {
        ZStack {
            LinearGradient(colors: [.midnight, .dusk], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                header
                reading
            }
            Color.black.opacity(dim).ignoresSafeArea().allowsHitTesting(false)
        }
        .sheet(item: $sheet) { panel in
            Group {
                switch panel {
                case .settings: SettingsSheet()
                case .nusach: NusachSheet()
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
        .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
            GuideView { seenGuide = true }
                .environment(\.layoutDirection, .rightToLeft)
        }
        .onChange(of: nusachRaw) { restart() }
        .onChange(of: scenePhase) { wake() }
        .onChange(of: keepAwake) { wake() }
        .onAppear { wake() }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button { sheet = .nusach } label: {
                Text(nusach.title)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 92, minHeight: 44)
            }
            .accessibilityHint("החלפת נוסח")
            SkyView(progress: progress).frame(height: 66)
            HStack(spacing: 0) {
                Button { seenGuide = false } label: {
                    Image(systemName: "questionmark.circle").frame(width: 44, height: 44)
                }
                .accessibilityLabel("מדריך")
                Button { sheet = .settings } label: {
                    Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44)
                }
                .accessibilityLabel("הגדרות")
            }
            .font(.title3)
        }
        .padding(.horizontal, 12)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private var reading: some View {
        GeometryReader { outer in
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 22) {
                        Text("קריאת שמע שעל המיטה")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Color.lavender)
                            .multilineTextAlignment(.center)
                            .accessibilityAddTraits(.isHeader)
                            .id("top")
                        ForEach(Library.siddur(nusach).sections) { portion($0) }
                        goodNight {
                            restart()
                            withAnimation { proxy.scrollTo("top", anchor: .top) }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity)
                    // onChange and not a PreferenceKey: the preference never arrived while scrolling,
                    // so the moon stayed lit to the very end
                    .background(GeometryReader { inner in
                        Color.clear.onChange(of: inner.frame(in: .named("scroll")), initial: true) { _, frame in
                            follow(frame, viewport: outer.size.height)
                        }
                    })
                }
                .id("\(nusachRaw)-\(round)")
                .coordinateSpace(name: "scroll")
            }
        }
    }

    private func follow(_ frame: CGRect, viewport: CGFloat) {
        let next = Night.progress(offset: -frame.minY, content: frame.height, viewport: viewport)
        // the two ends are always taken, so the last step to 100% is not lost
        if abs(next - progress) > 0.004 || (next != progress && (next == 0 || next == 1)) {
            progress = next
            wake()
        }
    }

    @ViewBuilder private func portion(_ p: Portion) -> some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                Rectangle().fill(Color.lavender.opacity(0.3)).frame(height: 1)
                Text(p.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.lavender)
                    .fixedSize()
                    .accessibilityAddTraits(.isHeader)
                Rectangle().fill(Color.lavender.opacity(0.3)).frame(height: 1)
            }
            let folded = p.folded == true
            let open = !folded || openFolds.contains(p.id)
            ForEach(p.blocks) { b in
                if b.k == "r" {
                    // a folded portion always shows the siddur's own instruction about when it is said
                    if rubrics || folded { rubric(b.t) }
                } else if open {
                    prayer(b)
                }
            }
            if folded {
                Button {
                    if open { openFolds.remove(p.id) } else { openFolds.insert(p.id) }
                } label: {
                    Label(open ? "לסגור את הוידוי" : "לפתוח את הוידוי", systemImage: open ? "chevron.up" : "chevron.down")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Color.lavender.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
                }
            }
        }
    }

    private func rubric(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(Color.mist)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private func prayer(_ b: Block) -> some View {
        let isTonight = b.night == Night.tonight
        let times = isTonight ? 3 : (b.times ?? 0)
        return VStack(spacing: 10) {
            if b.k == "w" {
                Text("בלחש").font(.caption.weight(.semibold)).foregroundStyle(Color.mist)
            }
            if let label = b.label {
                Text(isTonight ? "הלילה · " + label : label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isTonight ? Color.lavender : Color.mist)
            }
            Text(b.t)
                .font(.system(size: b.k == "w" ? size * 0.85 : size))
                .lineSpacing(size * 0.3)
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
            if let letters = b.letters {
                Text("(" + letters + ")").font(.caption).foregroundStyle(Color.mist)
            }
            if times > 0 { counter(b, times: times) }
        }
        .padding(isTonight ? 14 : 0)
        .overlay {
            if isTonight { RoundedRectangle(cornerRadius: 18).stroke(Color.lavender, lineWidth: 1.5) }
        }
    }

    private func counter(_ b: Block, times: Int) -> some View {
        let done = counts[b.src] ?? 0
        return Button {
            counts[b.src] = done >= times ? 0 : done + 1
            UIImpactFeedbackGenerator(style: done + 1 >= times ? .medium : .soft).impactOccurred()
            wake()
        } label: {
            HStack(spacing: 14) {
                ForEach(0..<times, id: \.self) { i in
                    Image(systemName: i < done ? "star.fill" : "star")
                }
            }
            .font(.title3)
            .foregroundStyle(Color.lavender)
            .frame(minWidth: 130, minHeight: 48)
            .background(Color.lavender.opacity(done >= times ? 0.22 : 0.08), in: Capsule())
        }
        .accessibilityLabel("אמרתי")
        .accessibilityValue(String(done) + " מתוך " + String(times))
        .accessibilityIdentifier("count-\(b.src)")
    }

    private func goodNight(again: @escaping () -> Void) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "moon.zzz.fill").font(.system(size: 54)).foregroundStyle(Color.lavender)
                .accessibilityHidden(true)
            Text("לילה טוב").font(.largeTitle.weight(.bold)).foregroundStyle(ink)
            Text("אפשר להניח את הטלפון. המסך ייכבה לבד.")
                .font(.footnote).foregroundStyle(Color.mist).multilineTextAlignment(.center)
            Button(action: again) {
                Text("להתחיל מההתחלה").frame(minHeight: 44)
            }
        }
        .padding(.vertical, 40)
    }

    private func restart() {
        counts = [:]
        openFolds = []
        progress = 0
        round += 1
    }

    /// The screen stays on while reading, but not all night: ten quiet minutes and the phone may sleep.
    private func wake() {
        sleeper?.cancel()
        let reading = scenePhase == .active && keepAwake && progress < 0.99
        UIApplication.shared.isIdleTimerDisabled = reading
        guard reading else { return }
        sleeper = Task { @MainActor in
            try? await Task.sleep(for: .seconds(600))
            if !Task.isCancelled { UIApplication.shared.isIdleTimerDisabled = false }
        }
    }
}

enum Panel: String, Identifiable {
    case settings, nusach
    var id: String { rawValue }
}
