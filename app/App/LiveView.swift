#if os(macOS)
import SwiftUI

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
            .accessibilityLabel("Live lesson")
            if let s = poller.state, let p = s.progress {
                ProgressView(value: min(1, max(0, p.pct / 100))).tint(Color.duke)
                HStack {
                    Text("\(trackNames[s.track] ?? s.track.capitalized) \(p.pct, specifier: "%.1f")%").bold()
                    Spacer()
                    Text("\(p.remaining) levels left").foregroundStyle(.secondary)
                }
                .font(.duke(.title3).monospacedDigit())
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
