#if os(macOS)
import SwiftUI
import AppKit
import Combine

/// One row of games/games.json, the single list of what Duke can play.
struct Game: Decodable, Identifiable, Hashable {
    let id, name, status, line, symbol, dir: String
    let steam: Int?
    let rom: String?
    let play: [String]?
    let duke: Bool?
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

    func load() {
        if let d = try? Data(contentsOf: Self.root.appendingPathComponent("games.json")),
           let g = try? JSONDecoder().decode([Game].self, from: d) { all = g }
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

struct GamesView: View {
    @ObservedObject private var games = Games.shared
    @ObservedObject private var poller = Poller.shared
    @AppStorage("hideDockIcon") private var hideDockIcon = true
    @State private var selection: String? = "duolingo"
    private let heads = [("playing", "Playing"), ("next", "Next up"), ("parked", "Parked"), ("beaten", "Beaten"), ("queue", "Queue")]
    private let timer = Timer.publish(every: 3, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                ForEach(heads, id: \.0) { key, title in
                    let rows = games.all.filter { $0.status == key }
                    if !rows.isEmpty {
                        Section(title) {
                            ForEach(rows) { g in
                                Label(g.name, systemImage: g.symbol).tag(g.id)
                            }
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 220)
        } detail: {
            if let g = games.all.first(where: { $0.id == selection }) { detail(g) }
            else { Text("Pick a game").foregroundStyle(.secondary) }
        }
        .frame(minWidth: 640, minHeight: 420)
        .onAppear {
            games.load()
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
        }
        .onDisappear { NSApp.setActivationPolicy(hideDockIcon ? .accessory : .regular) }
        .onReceive(timer) { _ in games.tick += 1 }
    }

    @ViewBuilder private func detail(_ g: Game) -> some View {
        let isDuolingo = g.duke == true
        let installed = games.installed(g)
        let running = isDuolingo ? (!poller.unreachable && poller.state != nil) : games.running(g)
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: g.symbol).font(.system(size: 28)).foregroundStyle(.white)
                    .frame(width: 64, height: 64).background(Color.duke, in: RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 2) {
                    Text(g.name).font(.duke(.title, .semibold))
                    Text(running ? "Playing now" : g.status.capitalized).foregroundStyle(running ? Color.duke : .secondary)
                }
            }
            Text(g.line)
            if isDuolingo, let s = poller.state {
                Text("\(s.xp.map { "\($0) XP" } ?? "") · \(s.streak.map { "\($0) day streak" } ?? "")").foregroundStyle(.secondary)
            }
            if !installed {
                Label(g.steam != nil ? "Not installed. Steam installs it." : "Needs your ROM at \(g.rom ?? "")", systemImage: "arrow.down.circle")
                    .foregroundStyle(.secondary)
            }
            HStack {
                if running {
                    Button("Stop") { games.stop(g) }
                } else if g.play != nil || isDuolingo {
                    Button("Let Duke play") { games.start(g) }.buttonStyle(.borderedProminent).tint(.duke).disabled(!installed)
                }
                if let s = g.steam {
                    Button(installed ? "Open in Steam" : "Install") {
                        NSWorkspace.shared.open(URL(string: "steam://\(installed ? "run" : "install")/\(s)")!)
                    }
                }
                Button("Folder") { NSWorkspace.shared.activateFileViewerSelecting([games.folder(g)]) }
                if FileManager.default.fileExists(atPath: games.logFile(g).path) {
                    Button("Log") { NSWorkspace.shared.open(games.logFile(g)) }
                }
            }
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .id(games.tick)
    }
}
#endif
