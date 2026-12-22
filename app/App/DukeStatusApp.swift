import SwiftUI
#if os(macOS)
import AppKit
#endif

@main
struct DukeStatusApp: App {
    #if os(macOS)
    @AppStorage("openAtLogin") private var openAtLogin = true
    @AppStorage("hideDockIcon") private var hideDockIcon = false
    #elseif os(iOS)
    @AppStorage("appearance") private var appearance = ""
    #endif

    init() {
        #if DEBUG
        chessBoardSelfCheck()
        recentItemsSelfCheck()
        #if os(macOS)
        steamPlayedSelfCheck()
        goalSelfCheck()
        #endif
        #endif
        #if os(macOS)
        // ponytail: the launchd LaunchAgent (com.nulljosh.cruise-status,
        // RunAtLoad+KeepAlive) already opens this at login and relaunches it
        // on crash. Registering as an SMAppService login item too made macOS
        // launch a SECOND copy on every boot (two menu-bar icons, neither
        // actually started). Unregister unconditionally instead of syncing
        // to the user's toggle — the LaunchAgent is the one launch path now.
        LoginItem.sync(enabled: false)
        _ = LoginCloser.launched   // start its clock now
        // ponytail: NSApp isn't wired up yet this early in App.init() (nil
        // unwrap crash) — NSApplication.shared always exists and does the same
        // thing, but bounce to the next runloop turn to be safe either way.
        let hide = UserDefaults.standard.object(forKey: "hideDockIcon") as? Bool ?? false
        let look = UserDefaults.standard.string(forKey: "appearance") ?? ""
        DispatchQueue.main.async {
            NSApplication.shared.setActivationPolicy(hide ? .accessory : .regular)
            applyAppearance(look)
        }
        // ponytail: self-heals the cloudflared tunnel on this already-running,
        // launchd-kept-alive process — no separate daemon for it.
        SolverProcess.watchTunnel()
        #endif
    }

    var body: some Scene {
        #if os(macOS)
        // ponytail: the menu bar dropdown (MenuBarPanel) already shows the board,
        // stats, and pause/start/settings/quit — a second full window duplicated
        // it for no reason. Menu bar only.
        // A real app first: the Games window is the main window and the Dock icon opens it. The menu bar item stays.
        // At login launchd passes --login: close the window the scene opens, stay in the menu bar.
        Window("Duke", id: "games") { GamesView().background(LoginCloser()) }
            .defaultSize(width: 860, height: 560)
        Window("Duke Live", id: "live") { LiveView() }
            .defaultSize(width: 720, height: 560)

        MenuBarExtra {
            MenuBarPanel()
        } label: {
            MenuBarLabel()
        }
        .menuBarExtraStyle(.window)

        Settings { SettingsView() }
        #else
        WindowGroup {
            #if os(watchOS)
            WatchView()
            #else
            ContentView().preferredColorScheme(appearance.isEmpty ? nil : appearance == "dark" ? .dark : .light)
            #endif
        }
        #endif
    }
}

#if os(macOS)
private struct LoginCloser: NSViewRepresentable {
    static let launched = Date()
    func makeNSView(context: Context) -> NSView {
        let v = NSView()
        // Only the window macOS opens at launch. One you open later stays open.
        if CommandLine.arguments.contains("--login"), Date().timeIntervalSince(Self.launched) < 3 {
            DispatchQueue.main.async { v.window?.close() }
        }
        return v
    }
    func updateNSView(_ v: NSView, context: Context) {}
}
#endif
