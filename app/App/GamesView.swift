#if os(macOS)
import SwiftUI
import AppKit
import Combine

/// One row of games/games.json, the single list of what Duke can play.
struct Game: Decodable, Identifiable, Hashable {
    let id, name, status, line, symbol, dir, color: String
    let steam: Int?
    let rom: String?
    let art: String?
    let play: [String]?
    let duke: Bool?
}

/// Steam's own count for one game.
struct SteamPlay {
    var minutes = 0
    var last: Date?

    /// Reads a localconfig.vdf: Software > Valve > Steam > apps > <app id> > Playtime, LastPlayed.
    static func read(_ vdf: String, into all: inout [Int: SteamPlay]) {
        var path: [String] = []
        var key: String?
        for match in vdf.matches(of: #/"(?:\\.|[^"\\])*"|[{}]/#) {
            let token = match.output
            if token == "{" { path.append(key ?? ""); key = nil }
            else if token == "}" { _ = path.popLast(); key = nil }
            else if let k = key {
                key = nil
                guard path.dropLast().suffix(3) == ["valve", "steam", "apps"], let id = path.last.flatMap({ Int($0) }), let n = Int(token.dropFirst().dropLast()) else { continue }
                if k == "playtime" { all[id, default: SteamPlay()].minutes += n }
                if k == "lastplayed", n > 0 {
                    let date = Date(timeIntervalSince1970: TimeInterval(n))
                    let newest = max(date, all[id]?.last ?? date)
                    all[id, default: SteamPlay()].last = newest
                }
            } else { key = token.dropFirst().dropLast().lowercased() }
        }
    }
}

// ponytail: personal tool run from source, so the repo path is hardcoded like SolverProcess's.
@MainActor
final class Games: ObservableObject {
    static let shared = Games()
    static let root = URL(fileURLWithPath: NSString(string: "~/Documents/Code/duke/games").expandingTildeInPath)
    private let support = URL(fileURLWithPath: NSString(string: "~/Library/Application Support/Duke").expandingTildeInPath)
    private let steamapps = URL(fileURLWithPath: NSString(string: "~/Library/Application Support/Steam/steamapps").expandingTildeInPath)
    @Published var all: [Game] = []
    @Published var tick = 0
    private var steamPlay: [Int: SteamPlay] = [:]

    func load() {
        if let d = try? Data(contentsOf: Self.root.appendingPathComponent("games.json")),
           let g = try? JSONDecoder().decode([Game].self, from: d) { all = g }
        let users = steamapps.deletingLastPathComponent().appendingPathComponent("userdata")
        var play: [Int: SteamPlay] = [:]
        for user in (try? FileManager.default.contentsOfDirectory(atPath: users.path)) ?? [] {
            if let vdf = try? String(contentsOf: users.appendingPathComponent("\(user)/config/localconfig.vdf"), encoding: .utf8) { SteamPlay.read(vdf, into: &play) }
        }
        steamPlay = play
        tick += 1
    }

    /// Play time comes from Steam. Last played is the newer of Steam's date and Duke's own log, so non-Steam games have one too.
    func history(_ g: Game) -> String {
        let steam = g.steam.flatMap { steamPlay[$0] }
        let logged = (try? FileManager.default.attributesOfItem(atPath: logFile(g).path))?[.modificationDate] as? Date
        var parts: [String] = []
        if let m = steam?.minutes, m > 0 {
            parts.append(m < 60 ? "\(m) min played" : "\((Double(m) / 60).formatted(.number.precision(.fractionLength(0...1)))) hours played")
        }
        if let last = [steam?.last, logged].compactMap({ $0 }).max() {
            parts.append("Last played \(last.formatted(date: .abbreviated, time: .omitted))")
        }
        return parts.joined(separator: " · ")
    }

    func folder(_ g: Game) -> URL { Self.root.appendingPathComponent(g.dir) }
    private func pidFile(_ g: Game) -> URL { support.appendingPathComponent("\(g.id).pid") }
    func logFile(_ g: Game) -> URL { support.appendingPathComponent("\(g.id).log") }

    /// Steam games need their appmanifest, emulator games need the ROM folder.
    func installed(_ g: Game) -> Bool {
        let fm = FileManager.default
        if let s = g.steam { return fm.fileExists(atPath: steamapps.appendingPathComponent("appmanifest_\(s).acf").path) }
        if let r = g.rom { return fm.fileExists(atPath: NSString(string: r).expandingTildeInPath) }
        return true
    }

    func running(_ g: Game) -> Bool {
        guard let s = try? String(contentsOf: pidFile(g), encoding: .utf8), let pid = Int32(s.trimmingCharacters(in: .whitespacesAndNewlines)) else { return false }
        return kill(pid, 0) == 0
    }

    func start(_ g: Game) {
        if g.duke == true { SolverProcess.start(track: UserDefaults.standard.string(forKey: "startTrack") ?? "chess"); return }
        guard let argv = g.play, !running(g) else { return }
        try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        p.arguments = argv
        p.currentDirectoryURL = folder(g)
        p.environment = ProcessInfo.processInfo.environment.merging(["PATH": "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"]) { _, n in n }
        FileManager.default.createFile(atPath: logFile(g).path, contents: nil)
        if let h = try? FileHandle(forWritingTo: logFile(g)) { p.standardOutput = h; p.standardError = h }
        guard (try? p.run()) != nil else { return }
        try? String(p.processIdentifier).write(to: pidFile(g), atomically: true, encoding: .utf8)
        tick += 1
    }

    // ponytail: SIGTERM to the driver only. Games that need a gentler stop (Papers) keep their own notes.
    func stop(_ g: Game) {
        if g.duke == true { Poller.shared.quit(); return }
        if let s = try? String(contentsOf: pidFile(g), encoding: .utf8), let pid = Int32(s.trimmingCharacters(in: .whitespacesAndNewlines)) { kill(pid, SIGTERM) }
        try? FileManager.default.removeItem(at: pidFile(g))
        tick += 1
    }
}

extension Game {
    var tint: Color {
        let v = Int(color, radix: 16) ?? 0x5a5a60
        return Color(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255)
    }
}

/// The game's own tile: its colour, its glyph in white, like the landing.
struct GameTile: View {
    let game: Game
    var size: CGFloat = 26
    var body: some View {
        let r = RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
        // `art` in games.json first, then Steam art cropped square; the rest keep the coloured glyph tile.
        if let u = (game.art ?? game.steam.map { "https://shared.cloudflare.steamstatic.com/store_item_assets/steam/apps/\($0)/library_600x900.jpg" }).flatMap(URL.init(string:)) {
            AsyncImage(url: u) { img in img.resizable().scaledToFill() } placeholder: { glyph }
                .frame(width: size, height: size).clipShape(r)
        } else { glyph }
    }

    private var glyph: some View {
        Image(systemName: game.symbol).font(.system(size: size * 0.5, weight: .semibold)).foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(game.tint.gradient, in: RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
    }
}

extension View {
    // Liquid Glass on macOS 26 and later, the closest material before it.
    @ViewBuilder func glassCard(_ r: CGFloat = 20) -> some View {
        if #available(macOS 26, *) { self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: r, style: .continuous)) }
        else { self.background(.regularMaterial, in: RoundedRectangle(cornerRadius: r, style: .continuous)) }
    }
    @ViewBuilder func glassButton(prominent: Bool = false) -> some View {
        if #available(macOS 26, *) { if prominent { self.buttonStyle(.glassProminent) } else { self.buttonStyle(.glass) } }
        else { if prominent { self.buttonStyle(.borderedProminent) } else { self.buttonStyle(.bordered) } }
    }
}

struct GamesView: View {
    @Environment(\.openWindow) private var openWindow
    @ObservedObject private var games = Games.shared
    @ObservedObject private var poller = Poller.shared
    @State private var selection: String? = "duolingo"
    @State private var query = ""
    @AppStorage("gamesFilter") private var filter = "all"
    private let heads = [("playing", "Playing"), ("next", "Next up"), ("parked", "Parked"), ("beaten", "Beaten"), ("queue", "Queue")]
    private let timer = Timer.publish(every: 3, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(heads, id: \.0) { key, title in
                    let rows = games.all.filter { $0.status == key && shown($0) }
                    if !rows.isEmpty {
                        Section(title) {
                            ForEach(rows) { g in
                                Label {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(g.name)
                                        Text(g.line).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                    }
                                } icon: { GameTile(game: g, size: 28) }.tag(g.id)
                            }
                        }
                    }
                }
            }
            .overlay { if !games.all.contains(where: shown) { Text("No games match").foregroundStyle(.secondary) } }
            .searchable(text: $query, placement: .sidebar, prompt: "Search games")
            .toolbar {
                Picker("Show", selection: $filter) {
                    Text("All games").tag("all")
                    Text("Installed").tag("installed")
                    Text("Playing").tag("playing")
                    Text("Beaten").tag("beaten")
                }
            }
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            if let g = games.all.first(where: { $0.id == selection }) { detail(g) }
            else { Text("Pick a game").foregroundStyle(.secondary) }
        }
        .frame(minWidth: 640, minHeight: 420)
        .onAppear {
            games.load()
            NSApp.activate(ignoringOtherApps: true)
        }
        .onReceive(timer) { _ in games.tick += 1 }
    }

    /// The search box and the Show menu together.
    private func shown(_ g: Game) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard q.isEmpty || g.name.localizedCaseInsensitiveContains(q) || g.line.localizedCaseInsensitiveContains(q) else { return false }
        switch filter {
        case "installed": return games.installed(g)
        case "playing", "beaten": return g.status == filter
        default: return true
        }
    }

    @ViewBuilder private func detail(_ g: Game) -> some View {
        let isDuolingo = g.duke == true
        let installed = games.installed(g)
        let running = isDuolingo ? (!poller.unreachable && poller.state != nil) : games.running(g)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                GameTile(game: g, size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(g.name).font(.duke(.title, .semibold))
                    Text(running ? "Playing now" : g.status.capitalized).foregroundStyle(running ? Color.duke : .secondary)
                }
            }
            Text(g.line)
            let history = games.history(g)
            if !history.isEmpty { Text(history).foregroundStyle(.secondary) }
            if isDuolingo, let s = poller.state {
                Text("\(s.xp.map { "\($0.formatted()) XP" } ?? "") · \(s.streak.map { "\($0) day streak" } ?? "")").foregroundStyle(.secondary)
                if let p = s.progress { CourseProgressView(state: s, progress: p).frame(maxWidth: 560) }
            }
            if !installed {
                Label(g.steam != nil ? "Not installed. Steam installs it." : "Needs your ROM at \(g.rom ?? "")", systemImage: "arrow.down.circle")
                    .foregroundStyle(.secondary)
            }
            HStack {
                if running {
                    if isDuolingo { Button("Watch live") { openWindow(id: "live") }.glassButton(prominent: true).tint(g.tint) }
                    Button("Stop") { games.stop(g) }.glassButton()
                } else if g.play != nil || isDuolingo {
                    Button("Let Duke play") { games.start(g) }.glassButton(prominent: true).tint(g.tint).disabled(!installed)
                }
                if let s = g.steam {
                    Button(installed ? "Open in Steam" : "Install") {
                        NSWorkspace.shared.open(URL(string: "steam://\(installed ? "run" : "install")/\(s)")!)
                    }.glassButton()
                }
                Button("Folder") { NSWorkspace.shared.activateFileViewerSelecting([games.folder(g)]) }.glassButton()
                if FileManager.default.fileExists(atPath: games.logFile(g).path) {
                    Button("Log") { NSWorkspace.shared.open(games.logFile(g)) }.glassButton()
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(LinearGradient(colors: [g.tint.opacity(0.35), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
        .id(games.tick)
    }
}
#endif
