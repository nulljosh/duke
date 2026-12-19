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
    /// How far along, where the game has a number for it: 14 of 31 days.
    let done, goal: Int?
    let unit: String?
    /// The app that owns the window, when it is not the game's own name.
    let window: String?

    var progress: Double? {
        guard let done, let goal, goal > 0 else { return nil }
        return min(1, max(0, Double(done) / Double(goal)))
    }
    var progressText: String { "\(done ?? 0) of \(goal ?? 0) \(unit ?? "")" }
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
    private var steamTimes: [Int: PlayTime] = [:]

    func load() {
        if let d = try? Data(contentsOf: Self.root.appendingPathComponent("games.json")),
           let g = try? JSONDecoder().decode([Game].self, from: d) { all = g }
        readSteamTimes()
        tick += 1
    }

    /// One folder per Steam account on this Mac; the one played longest wins.
    private func readSteamTimes() {
        let users = steamapps.deletingLastPathComponent().appendingPathComponent("userdata")
        steamTimes = [:]
        for u in (try? FileManager.default.contentsOfDirectory(at: users, includingPropertiesForKeys: nil)) ?? [] {
            guard let t = try? String(contentsOf: u.appendingPathComponent("config/localconfig.vdf"), encoding: .utf8) else { continue }
            steamTimes.merge(PlayTime.steam(t)) { $0.minutes >= $1.minutes ? $0 : $1 }
        }
    }

    /// Steam's own count when it has one, else what Duke has played.
    func played(_ g: Game) -> PlayTime {
        if let s = g.steam, let t = steamTimes[s] { return t }
        let d = UserDefaults.standard
        return PlayTime(minutes: d.integer(forKey: "played.\(g.id)"), last: d.object(forKey: "lastPlayed.\(g.id)") as? Date)
    }

    /// Adds the run that just ended. It began when the pid file was written; if the driver quit by itself, it ended at its last log line.
    private func settle(_ g: Game, end: Date? = nil) {
        func written(_ u: URL) -> Date? { (try? FileManager.default.attributesOfItem(atPath: u.path))?[.modificationDate] as? Date }
        guard let began = written(pidFile(g)) else { return }
        let ended = max(began, end ?? written(logFile(g)) ?? began)
        let d = UserDefaults.standard
        d.set(d.integer(forKey: "played.\(g.id)") + Int(ended.timeIntervalSince(began) / 60), forKey: "played.\(g.id)")
        d.set(ended, forKey: "lastPlayed.\(g.id)")
        try? FileManager.default.removeItem(at: pidFile(g))
    }

    /// Every few seconds while the window is open.
    func refresh() {
        for g in all where g.duke != true && !running(g) { settle(g) }
        tick += 1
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
        settle(g)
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
        if let s = try? String(contentsOf: pidFile(g), encoding: .utf8), let pid = Int32(s.trimmingCharacters(in: .whitespacesAndNewlines)) {
            if running(g) { kill(pid, SIGTERM); settle(g, end: Date()) } else { settle(g) }
        }
        tick += 1
    }
}

extension Game {
    var cover: URL? {
        (art ?? steam.map { "https://shared.cloudflare.steamstatic.com/store_item_assets/steam/apps/\($0)/library_600x900.jpg" }).flatMap(URL.init(string:))
    }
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
        if let u = game.cover {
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

/// The box art, upright like a Steam library, with the name and how far along it is under it.
struct GameCover: View {
    let game: Game
    let running: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Rectangle().fill(game.tint.gradient).aspectRatio(2 / 3, contentMode: .fit)
                .overlay {
                    if let u = game.cover {
                        AsyncImage(url: u) { $0.resizable().scaledToFill() } placeholder: { glyph }
                    } else { glyph }
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(game.name).font(.callout.weight(.medium)).lineLimit(1)
            if running { Text("Playing now").font(.caption).foregroundStyle(Color.duke) }
            else if game.progress != nil { Text(game.progressText).font(.caption).foregroundStyle(.secondary) }
            else { Text(game.status.capitalized).font(.caption).foregroundStyle(.secondary) }
            // Every cell keeps the bar's height, so the rows line up.
            progressBar(game.progress ?? 0).opacity(game.progress == nil ? 0 : 1).accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .help(game.line)
        .accessibilityElement(children: .combine)
    }
    private var glyph: some View { Image(systemName: game.symbol).font(.system(size: 44, weight: .semibold)).foregroundStyle(.white) }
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
    @State private var last = "duolingo"
    @AppStorage("gamesGrid") private var grid = false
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
                                        Text(g.line).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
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
                Picker("View", selection: $grid) {
                    Label("One game", systemImage: "sidebar.left").tag(false)
                    Label("Covers", systemImage: "square.grid.2x2").tag(true)
                }
                .pickerStyle(.segmented)
                Picker("Show", selection: $filter) {
                    Text("All games").tag("all")
                    Text("Installed").tag("installed")
                    Text("Playing").tag("playing")
                    Text("Beaten").tag("beaten")
                }
            }
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            if grid { covers }
            else if let g = games.all.first(where: { $0.id == selection }) { ScrollView { detail(g) }.background(wash(g)) }
            else { Text("Pick a game").foregroundStyle(.secondary) }
        }
        .frame(minWidth: 640, minHeight: 420)
        .onAppear {
            games.load()
            NSApp.activate(ignoringOtherApps: true)
        }
        .onReceive(timer) { _ in games.refresh() }
        // The covers have no selected row, so picking any game in the list leaves them, the same as clicking a cover.
        .onChange(of: selection) { _, new in if let new { last = new; grid = false } }
        .onChange(of: grid, initial: true) { _, on in selection = on ? nil : selection ?? last }
        .task { if poller.state == nil { poller.start() } }
    }

    private var covers: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130, maximum: 190), spacing: 18)], spacing: 22) {
                ForEach(heads, id: \.0) { key, _ in
                    ForEach(games.all.filter { $0.status == key && shown($0) }) { g in
                        Button { selection = g.id; grid = false } label: { GameCover(game: g, running: isRunning(g)) }.buttonStyle(.plain)
                    }
                }
            }
            .padding(24)
        }
    }

    private func isRunning(_ g: Game) -> Bool { g.duke == true ? (!poller.unreachable && poller.state != nil) : games.running(g) }

    private func wash(_ g: Game) -> some View {
        LinearGradient(colors: [g.tint.opacity(0.35), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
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
        let running = isRunning(g)
        let time = games.played(g)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                GameTile(game: g, size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(g.name).font(.duke(.title, .semibold))
                    Text(running ? "Playing now" : g.status.capitalized).foregroundStyle(running ? Color.duke : .secondary)
                }
            }
            Text(g.line).fixedSize(horizontal: false, vertical: true)
            if let p = g.progress {
                VStack(alignment: .leading, spacing: 6) {
                    Text(g.progressText).font(.callout.monospacedDigit())
                    progressBar(p, height: 8)
                }
                .frame(maxWidth: 560)
            }
            if !isDuolingo, time.text != nil || time.last != nil {
                HStack(spacing: 18) {
                    if let t = time.text { Label("\(t) played", systemImage: "clock") }
                    if let d = time.last { Label("Last played \(d.formatted(date: .abbreviated, time: .omitted))", systemImage: "calendar") }
                }
                .font(.callout).foregroundStyle(.secondary)
            }
            if running, !isDuolingo { GameScreen(game: g) }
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
        if isDuolingo, poller.events.contains(where: \.isLesson) { recent }
    }

    /// The last few lessons, puzzles and matches, in the space under Duolingo's card.
    private var recent: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent lessons").font(.headline)
            ForEach(Array(poller.events.filter(\.isLesson).prefix(8).enumerated()), id: \.offset) { _, e in
                HStack(spacing: 10) {
                    Image(systemName: e.ok == false ? "xmark.circle.fill" : "checkmark.circle.fill")
                        .foregroundStyle(e.ok == false ? Color.red : Color.duke).accessibilityHidden(true)
                    Text(e.summary)
                    if let t = e.track { Text(trackNames[t] ?? t.capitalized).foregroundStyle(.secondary) }
                    Spacer()
                    if let d = dukeDateFormatter.date(from: e.at) { Text(d, style: .time).foregroundStyle(.secondary).monospacedDigit() }
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .padding([.horizontal, .bottom], 24)
    }
}
#endif
