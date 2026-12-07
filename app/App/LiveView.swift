#if os(macOS)
import SwiftUI

/// Drawn by hand because ProgressView goes grey when its window is not in front.
func progressBar(_ fraction: Double, height: CGFloat = 4) -> some View {
    GeometryReader { geo in
        ZStack(alignment: .leading) {
            Capsule().fill(Color.primary.opacity(0.12))
            Capsule().fill(Color.duke).frame(width: geo.size.width * fraction)
        }
    }
    .frame(height: height)
    .accessibilityElement()
    .accessibilityLabel("Progress")
    .accessibilityValue(Text(fraction, format: .percent.precision(.fractionLength(1))))
}

/// Percent, a thick bar, and the measured pace. The runner needs about 5 minutes after a start to measure one.
struct CourseProgressView: View {
    let state: RunState
    let progress: CourseProgress

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(trackNames[state.track] ?? state.track.capitalized) \(progress.pct, specifier: "%.1f")%").font(.duke(.title2, .semibold))
                Spacer()
                Text("\(progress.remaining) levels left").foregroundStyle(.secondary)
            }
            progressBar(min(1, max(0, progress.pct / 100)), height: 12)
            HStack(alignment: .top) {
                stat(progress.levelsPerHour.map { $0.formatted(.number.precision(.fractionLength(0))) }, "Levels an hour")
                stat(progress.etaText, "Time left")
                stat(state.xpToday?.formatted(), "XP today")
                stat(state.lessons.formatted(), "Lessons this run")
            }
        }
        .monospacedDigit()
    }

    private func stat(_ value: String?, _ label: LocalizedStringKey) -> some View {
        VStack(spacing: 2) {
            Text(value ?? "–").font(.duke(.title3, .semibold))
            Text(label).font(.duke(.caption)).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Its own window: the runner's browser, redrawn every 2 seconds, with course progress under it.
// ponytail: stills, not video. Only polls while the window is open; stream it if 2s ever feels slow.
struct LiveView: View {
    @ObservedObject private var poller = Poller.shared

    var body: some View {
        VStack(spacing: 12) {
            TimelineView(.periodic(from: .now, by: 2)) { t in
                AuthedImage(url: URL(string: "http://\(poller.host)/screenshot?t=\(Int(t.date.timeIntervalSince1970))"), token: poller.token)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background { ProgressView().environment(\.colorScheme, .light) }
            .background(.white, in: RoundedRectangle(cornerRadius: 12))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityElement()
            .accessibilityLabel("Live lesson")
            if let s = poller.state, let p = s.progress {
                CourseProgressView(state: s, progress: p)
            } else if poller.unreachable {
                Label("Not running", systemImage: "wifi.slash").foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(minWidth: 480, minHeight: 400)
        .task { poller.start() }
    }
}
#endif
