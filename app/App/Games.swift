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

/// "3 of 49 achievements", from the page Steam caches for a game in librarycache/<app>.json: a list of [name, {data}] pairs.
func steamAchievements(_ json: Data) -> String? {
    guard let rows = try? JSONSerialization.jsonObject(with: json) as? [[Any]],
          let row = rows.first(where: { $0.first as? String == "achievements" }), row.count > 1,
          let d = (row[1] as? [String: Any])?["data"] as? [String: Any],
          let have = d["nAchieved"] as? Int, let of = d["nTotal"] as? Int, of > 0 else { return nil }
    return "\(have) of \(of) achievements"
}

/// Every library folder Steam knows, from libraryfolders.vdf, so a game on another drive counts as installed.
func steamLibraries(_ vdf: String) -> [String] { vdf.matches(of: /"path"\s*"([^"]+)"/).map { String($0.1) } }

#if DEBUG
func steamPlayedSelfCheck() {
    assert(steamLibraries(#""libraryfolders" { "0" { "path" "/a/Steam" "apps" { "42" "1" } } "1" { "path" "/Volumes/My Drive/Steam" } }"#) == ["/a/Steam", "/Volumes/My Drive/Steam"])
    assert(steamAchievements(Data(#"[["x",{"data":"y"}],["achievements",{"data":{"nAchieved":3,"nTotal":49}}]]"#.utf8)) == "3 of 49 achievements")
    assert(steamAchievements(Data("[]".utf8)) == nil)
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
    private var libraries: [URL] = []
    private var played: [String: Played] = [:]
    private var achievements: [String: String] = [:]

    func load() {
        if let d = try? Data(contentsOf: Self.root.appendingPathComponent("games.json")),
           let g = try? JSONDecoder().decode([Game].self, from: d) { all = g }
        let folders = (try? String(contentsOf: steamapps.appendingPathComponent("libraryfolders.vdf"), encoding: .utf8)) ?? ""
        libraries = [steamapps] + steamLibraries(folders).map { URL(fileURLWithPath: $0).appendingPathComponent("steamapps") }
        let users = steamapps.deletingLastPathComponent().appendingPathComponent("userdata")
        let accounts = (try? FileManager.default.contentsOfDirectory(at: users, includingPropertiesForKeys: nil)) ?? []
        for g in all {
            achievements[g.id] = g.steam.flatMap { id in
                accounts.compactMap { try? Data(contentsOf: $0.appendingPathComponent("config/librarycache/\(id).json")) }.compactMap(steamAchievements).first
            }
        }
        let configs = accounts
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
            return ["\(time) played, last on \(p.last.formatted(date: .abbreviated, time: .omitted))", achievements[g.id]].compactMap { $0 }.joined(separator: " · ")
        }
        guard let last = try? logFile(g).resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate else { return nil }
        return "Last played \(last.formatted(date: .abbreviated, time: .omitted))"
    }

    /// Steam games need their appmanifest in any Steam library, emulator games need the ROM folder.
    func installed(_ g: Game) -> Bool {
        let fm = FileManager.default
        if let s = g.steam { return libraries.contains { fm.fileExists(atPath: $0.appendingPathComponent("appmanifest_\(s).acf").path) } }
        if let r = g.rom { return fm.fileExists(atPath: NSString(string: r).expandingTildeInPath) }
        return true
    }

    func running(_ g: Game) -> Bool {
        guard let s = try? String(contentsOf: pidFile(g), encoding: .utf8), let pid = Int32(s.trimmingCharacters(in: .whitespacesAndNewlines)) else { return false }
        return kill(pid, 0) == 0
    }

    /// The newest picture the game saved since this run began (`at` is when), or the saved frame the website shows.
    // ponytail: a game that never writes to its shots folder has no live picture. Grabbing its window needs Screen Recording.
    func frame(_ g: Game) -> (url: URL, at: Date?)? {
        func date(_ u: URL) -> Date? { try? FileManager.default.attributesOfItem(atPath: u.path)[.modificationDate] as? Date }
        if running(g), let began = date(pidFile(g)) {
            let files = (try? FileManager.default.contentsOfDirectory(at: folder(g).appendingPathComponent("shots"), includingPropertiesForKeys: nil)) ?? []
            let new = files.filter { ["png", "jpg"].contains($0.pathExtension) }.compactMap { u in date(u).map { (url: u, at: $0) } }.max { $0.at < $1.at }
            if let new, new.at > began { return (new.url, new.at) }
        }
        let saved = Self.root.deletingLastPathComponent().appendingPathComponent("web/shots/\(g.id).jpg")
        return FileManager.default.fileExists(atPath: saved.path) ? (saved, nil) : nil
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
#endif
