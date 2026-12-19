#if os(macOS)
import ScreenCaptureKit
import SwiftUI

/// How long a game has been played and when it last was. Steam keeps both for its own games; Duke keeps them for the rest.
struct PlayTime: Equatable {
    var minutes = 0
    var last: Date?

    /// "12h 5m", "45m", or nil when nothing was played.
    var text: String? {
        guard minutes > 0 else { return nil }
        return minutes < 60 ? "\(minutes)m" : minutes % 60 == 0 ? "\(minutes / 60)h" : "\(minutes / 60)h \(minutes % 60)m"
    }

    /// Every app in Steam's localconfig.vdf that has a LastPlayed or a Playtime (in minutes), by app id.
    // ponytail: reads the two lines it needs, not the whole VDF grammar.
    static func steam(_ vdf: String) -> [Int: PlayTime] {
        var out: [Int: PlayTime] = [:]
        var path: [String] = [], name = ""
        for line in vdf.split(whereSeparator: \.isNewline) {
            let words = line.split(separator: "\"", omittingEmptySubsequences: false).enumerated().filter { $0.offset % 2 == 1 }.map { String($0.element) }
            let bare = line.trimmingCharacters(in: .whitespaces)
            if bare == "{" { path.append(name) } else if bare == "}" { _ = path.popLast() }
            else if words.count == 1 { name = words[0] }
            else if words.count == 2, path.count > 1, path[path.count - 2] == "apps", let id = Int(path[path.count - 1]), let n = Int(words[1]), n > 0 {
                if words[0] == "LastPlayed" { out[id, default: PlayTime()].last = Date(timeIntervalSince1970: TimeInterval(n)) }
                if words[0] == "Playtime" { out[id, default: PlayTime()].minutes = n }
            }
        }
        return out
    }
}

/// The running game's own window, redrawn every few seconds while the detail is open.
// ponytail: stills, like LiveView. macOS asks once for Screen Recording, and only after the button is pressed.
struct GameScreen: View {
    let game: Game
    @State private var shot: CGImage?
    @State private var allowed = CGPreflightScreenCaptureAccess()
    @State private var looked = false

    var body: some View {
        Group {
            if let shot {
                Image(decorative: shot, scale: 1).resizable().scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityElement().accessibilityLabel("\(game.name), live")
            } else if !allowed {
                Button("Show its screen") { allowed = CGRequestScreenCaptureAccess() }.glassButton()
                    .help("macOS asks for Screen Recording once, then wants Duke reopened.")
            } else if looked {
                Text("No window to show").font(.callout).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: 560, maxHeight: 320, alignment: .leading)
        .task(id: "\(game.id) \(allowed)") {
            shot = nil; looked = false
            while allowed, !Task.isCancelled {
                shot = await Self.capture(game)
                looked = true
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    /// Letters and digits only, so "Papers, Please" finds "PapersPlease".
    nonisolated static func plain(_ s: String) -> String { s.lowercased().filter { $0.isLetter || $0.isNumber } }

    /// `window` in games.json names the app when it is not the game's own name (an emulator).
    nonisolated static func matches(_ game: Game, app: String, title: String) -> Bool {
        let want = plain(game.window ?? game.name)
        return plain(app) == want || (game.window == nil && plain(title) == want)
    }

    nonisolated static func capture(_ game: Game) async -> CGImage? {
        guard let content = try? await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: false) else { return nil }
        let mine = content.windows.filter { matches(game, app: $0.owningApplication?.applicationName ?? "", title: $0.title ?? "") }
        guard let w = mine.max(by: { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }), w.frame.width > 100, w.frame.height > 100 else { return nil }
        let c = SCStreamConfiguration()
        let k = min(1, 1120 / w.frame.width)
        c.width = Int(w.frame.width * k); c.height = Int(w.frame.height * k)
        c.showsCursor = false
        return try? await SCScreenshotManager.captureImage(contentFilter: SCContentFilter(desktopIndependentWindow: w), configuration: c)
    }
}
#endif
