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
    let goal: Goal?
}

/// What finishing means in one number: 201 treasures, 8 badges. `key` reads how far it is from the last row of the
/// game's own progress.jsonl; `have` is for games without that log.
struct Goal: Decodable, Hashable {
    let of: Int
    let unit: String
    let key: String?
    let have: Int?

    func reached(_ log: String?) -> Int? {
        guard let key else { return have }
        guard let row = log?.split(whereSeparator: \.isNewline).last,
              let o = try? JSONSerialization.jsonObject(with: Data(row.utf8)) as? [String: Any] else { return nil }
        return o[key] as? Int
    }
}

struct Played: Equatable { let minutes: Int; let last: Date }

/// Steam keeps minutes played and the last session for every game in localconfig.vdf, so nothing here has to count.
/// The same id shows up in several blocks of that file; only the one with both numbers is the play record.
func steamPlayed(_ vdf: String, app: Int) -> Played? {
    let block = try! Regex(#""\#(app)"\s*\{([^{}]*)"#)
    for m in vdf.matches(of: block) {
        let body = String(m.output[1].substring ?? "")
        if let l = body.firstMatch(of: /"LastPlayed"\s*"(\d+)"/), let p = body.firstMatch(of: /"Playtime"\s*"(\d+)"/),
           let last = Double(l.1), let min = Int(p.1), last > 0 { return Played(minutes: min, last: Date(timeIntervalSince1970: last)) }
    }
    return nil
}

#if DEBUG
func steamPlayedSelfCheck() {
    let vdf = #"""
    "apps" { "42" { "cloud" { "x" "1" } } "4" { "LastPlayed" "100" "Playtime" "9" } "42" { "LastPlayed" "1797106963" "Playtime" "201" "cloud" { } } "7" { "LastPlayed" "0" "Playtime" "0" } }
    """#
    assert(steamPlayed(vdf, app: 42) == Played(minutes: 201, last: Date(timeIntervalSince1970: 1797106963)))
    assert(steamPlayed(vdf, app: 7) == nil && steamPlayed(vdf, app: 9) == nil)
}

func goalSelfCheck() {
    let g = Goal(of: 8, unit: "badges", key: "badges", have: nil)
    assert(g.reached("{\"badges\": 0}\n{\"badges\": 1, \"note\": \"x\"}\n") == 1)
    assert(g.reached("{\"day\": 3}") == nil && g.reached("") == nil && g.reached(nil) == nil)
    assert(Goal(of: 32, unit: "cubes", key: nil, have: 32).reached(nil) == 32)
}
#endif

// ponytail: personal tool run from source, so the repo path is hardcoded like SolverProcess's.
@MainActor
final class Games: ObservableObject {
    static let shared = Games()
    static let root = URL(fileURLWithPath: NSString(string: "~/Documents/Code/duke/games").expandingTildeInPath)
    private let support = URL(fileURLWithPath: NSString(string: "~/Library/Application Support/Duke").expandingTildeInPath)
    private let steamapps = URL(fileURLWithPath: NSString(string: "~/Library/Application Support/Steam/steamapps").expandingTildeInPath)
    @Published var all: [Game] = []
    @Published var tick = 0
    private(set) var reached: [String: Int] = [:]
    private var played: [String: Played] = [:]

    func load() {
        if let d = try? Data(contentsOf: Self.root.appendingPathComponent("games.json")),
           let g = try? JSONDecoder().decode([Game].self, from: d) { all = g }
        let users = steamapps.deletingLastPathComponent().appendingPathComponent("userdata")
        let configs = ((try? FileManager.default.contentsOfDirectory(at: users, includingPropertiesForKeys: nil)) ?? [])
            .compactMap { try? String(contentsOf: $0.appendingPathComponent("config/localconfig.vdf"), encoding: .utf8) }
        for g in all { played[g.id] = g.steam.flatMap { id in configs.compactMap { steamPlayed($0, app: id) }.max { $0.last < $1.last } } }
        refresh()
    }

    /// Every few seconds while the window is open, so a bar moves as Duke plays.
    func refresh() {
        for g in all { reached[g.id] = g.goal?.reached(try? String(contentsOf: folder(g).appendingPathComponent("progress.jsonl"), encoding: .utf8)) }
        tick += 1
    }

    /// "14 of 31 days"
    func goalLine(_ g: Game) -> String? { g.goal.flatMap { goal in reached[g.id].map { "\($0) of \(goal.of) \(goal.unit)" } } }

    func folder(_ g: Game) -> URL { Self.root.appendingPathComponent(g.dir) }
    private func pidFile(_ g: Game) -> URL { support.appendingPathComponent("\(g.id).pid") }
    func logFile(_ g: Game) -> URL { support.appendingPathComponent("\(g.id).log") }

    /// "3h 21m played, last on Dec 12, 2026", or only the date for a game outside Steam (from Duke's own run log).
    func playedLine(_ g: Game) -> String? {
        if let p = played[g.id] {
            let time = Duration.seconds(p.minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .narrow))
            return "\(time) played, last on \(p.last.formatted(date: .abbreviated, time: .omitted))"
        }
        guard let last = try? logFile(g).resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate else { return nil }
        return "Last played \(last.formatted(date: .abbreviated, time: .omitted))"
    }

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
    var steamCover: URL? { steam.flatMap { URL(string: "https://shared.cloudflare.steamstatic.com/store_item_assets/steam/apps/\($0)/library_600x900.jpg") } }
}

/// The game's own tile: its colour, its glyph in white, like the landing.
struct GameTile: View {
    let game: Game
    var size: CGFloat = 26
    var body: some View {
        let r = RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
        // `art` in games.json first, then Steam art cropped square; the rest keep the coloured glyph tile.
        if let u = game.art.flatMap(URL.init(string:)) ?? game.steamCover {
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

/// A tall box cover: Steam's own, or the game's tile on its colour.
struct GameCover: View {
    let game: Game
    var body: some View {
        Rectangle().fill(game.tint.gradient)
            .aspectRatio(2 / 3, contentMode: .fit)
            .overlay {
                if let u = game.steamCover {
                    AsyncImage(url: u) { img in img.resizable().scaledToFill() } placeholder: {
                        Image(systemName: game.symbol).font(.system(size: 40, weight: .semibold)).foregroundStyle(.white)
                    }
                } else { GameTile(game: game, size: 72) }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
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
    @State private var selection: String? = UserDefaults.standard.string(forKey: "game") ?? "duolingo"   // `Duke -game pikmin` opens on that one, `-game covers` on the grid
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
                                        Text(g.line).font(.caption).foregroundStyle(.secondary).lineLimit(4)
                                        if let f = fraction(g) { progressBar(f).padding(.top, 4) }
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
            if let g = games.all.first(where: { $0.id == selection }) {
                detail(g).toolbar {
                    Button("Covers", systemImage: "square.grid.2x2") { selection = nil }.help("Show every game as a cover")
                }
            } else { covers }
        }
        .frame(minWidth: 640, minHeight: 420)
        .onAppear {
            games.load()
            NSApp.activate(ignoringOtherApps: true)
        }
        .onReceive(timer) { _ in games.refresh() }
    }

    /// How far a game is, 0 to 1. Duolingo's is the course the runner is on now.
    private func fraction(_ g: Game) -> Double? {
        if g.duke == true { return poller.state?.progress.map { min(1, max(0, $0.pct / 100)) } }
        guard let goal = g.goal, let have = games.reached[g.id], goal.of > 0 else { return nil }
        return min(1, max(0, Double(have) / Double(goal.of)))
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

    /// Every game as a cover, for when none is picked. The search box and the Show menu narrow it too.
    private var covers: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120, maximum: 180), spacing: 20, alignment: .top)], spacing: 24) {
                ForEach(heads, id: \.0) { key, title in
                    ForEach(games.all.filter { $0.status == key && shown($0) }) { g in
                        Button { selection = g.id } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                GameCover(game: g).padding(.bottom, 4)
                                Text(g.name).fontWeight(.medium).lineLimit(1)
                                Text(games.goalLine(g) ?? title).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                if let f = fraction(g) { progressBar(f).padding(.top, 2) }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(24)
        }
        .overlay { if !games.all.contains(where: shown) { Text("No games match").foregroundStyle(.secondary) } }
    }

    @ViewBuilder private func detail(_ g: Game) -> some View {
        let isDuolingo = g.duke == true
        let installed = games.installed(g)
        let running = isDuolingo ? (!poller.unreachable && poller.state != nil) : games.running(g)
        let recent = isDuolingo ? recentItems(poller.events) : []
        ScrollView {
        VStack(alignment: .leading, spacing: 16) {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                GameTile(game: g, size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(g.name).font(.duke(.title, .semibold))
                    Text(running ? "Playing now" : g.status.capitalized).foregroundStyle(running ? Color.duke : .secondary)
                }
            }
            Text(g.line)
            if let line = games.goalLine(g), let f = fraction(g) {
                VStack(spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(line).font(.duke(.title2, .semibold))
                        Spacer()
                        Text(f, format: .percent.precision(.fractionLength(0))).foregroundStyle(.secondary)
                    }
                    progressBar(f, height: 12)
                }
                .monospacedDigit()
                .frame(maxWidth: 560)
            }
            if let played = games.playedLine(g) { Text(played).foregroundStyle(.secondary) }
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
        if !recent.isEmpty { recentCard(recent) }
        }
        .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(LinearGradient(colors: [g.tint.opacity(0.35), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    private func recentCard(_ items: [RecentItem]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Recent").font(.duke(.headline, .semibold)).padding(.bottom, 8)
            ForEach(items) { i in
                if i != items.first { Divider() }
                HStack(spacing: 12) {
                    Text(i.text).fontWeight(i.finished ? .semibold : .regular)
                    Spacer()
                    if let xp = i.xp { Text("+\(xp) XP").foregroundStyle(Color.duke) }
                    Text(i.at, style: .time).foregroundStyle(.secondary).frame(minWidth: 64, alignment: .trailing)
                }
                .monospacedDigit()
                .padding(.vertical, 8)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}
#endif
