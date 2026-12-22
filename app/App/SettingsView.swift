import SwiftUI
#if os(macOS)
import AppKit
#endif

struct SettingsView: View {
    @AppStorage("cruiseHost") private var host = "localhost:8737"
    @AppStorage("cruiseToken") private var token = ""
    @AppStorage("soundEnabled") private var soundEnabled = false
    @AppStorage("appLanguage") private var appLanguage = ""   // "" = follow the system
    @AppStorage("appearance") private var appearance = ""     // "" = follow the system
    #if os(macOS)
    @AppStorage("backgroundRun") private var backgroundRun = true
    @AppStorage("startTrack") private var startTrack = "chess"
    @AppStorage("hideDockIcon") private var hideDockIcon = false
    // One picker replaces the old enabled-toggle + mode-picker + stepper cluster.
    // "" is off; otherwise it mirrors run.mjs's cycle.mode.
    @AppStorage("menuBarShows") private var menuBarShows = "xp"
    @AppStorage("autoSwitch") private var autoSwitch = "balance"
    @AppStorage("balanceScope") private var balanceScope = "all"
    @AppStorage("cycleMinutes") private var cycleMinutes = 20
    @AppStorage("cycleCount") private var cycleCount = 5
    #endif

    private var connection: some View {
        Section("Connection") {
            TextField("Mac address", text: $host)
            SecureField("API token", text: $token)
        }
    }

    var body: some View {
        Form {
            #if !os(macOS)
            connection
            #endif

            #if os(macOS)
            Section("Playing") {
                Picker("Start track", selection: $startTrack) {
                    ForEach(tracks, id: \.self) { t in Text(trackNames[t] ?? t.capitalized).tag(t) }
                }
                Picker("Menu bar shows", selection: $menuBarShows) {
                    Text("XP today").tag("xp")
                    Text("Current question").tag("question")
                }
                Picker("Auto-switch", selection: $autoSwitch) {
                    Text("Off").tag("")
                    Text("Whichever is furthest behind").tag("balance")
                    Text("Every X minutes").tag("time")
                    Text("Every X lessons").tag("count")
                }
                .onChange(of: autoSwitch) { syncCycle() }

                if autoSwitch == "balance" {
                    // Everything by default — a course that started late should not
                    // be starved. Narrow it to chess+math when you specifically
                    // want those two finished, since they sit near 70% while every
                    // language course is still under 3%.
                    Picker("Balance across", selection: $balanceScope) {
                        Text("Everything").tag("all")
                        Text("Chess and Math only").tag("core")
                    }
                    .onChange(of: balanceScope) { syncCycle() }
                } else if autoSwitch == "time" || autoSwitch == "count" {
                    Stepper(
                        autoSwitch == "time" ? "\(cycleMinutes) minutes" : "\(cycleCount) lessons",
                        value: autoSwitch == "time" ? $cycleMinutes : $cycleCount,
                        in: 1...180
                    )
                    .onChange(of: cycleMinutes) { syncCycle() }
                    .onChange(of: cycleCount) { syncCycle() }
                }
            }
            #endif

            Section("App") {
                // ponytail: writes AppleLanguages, which only takes effect on relaunch —
                // SwiftUI can't re-resolve an already-loaded string catalog in place.
                // "System" clears the override and goes back to the OS setting.
                Picker("Language", selection: $appLanguage) {
                    Text("System").tag("")
                    ForEach(appLanguages, id: \.code) { l in Text(l.name).tag(l.code) }
                }
                .onChange(of: appLanguage) { _, new in
                    if new.isEmpty { UserDefaults.standard.removeObject(forKey: "AppleLanguages") }
                    else { UserDefaults.standard.set([new], forKey: "AppleLanguages") }
                }
                #if !os(watchOS)   // a watch is always dark
                Picker("Appearance", selection: $appearance) {
                    Text("Match system").tag("")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                #if os(macOS)
                .onChange(of: appearance) { _, new in applyAppearance(new) }
                #endif
                #endif
                Toggle("Sound effects", isOn: $soundEnabled)
                #if os(macOS)
                Toggle("Works in the background (even when closed)", isOn: $backgroundRun)
                Toggle("Hide app icon in the Dock", isOn: $hideDockIcon)
                    .onChange(of: hideDockIcon) { NSApp.setActivationPolicy($1 ? .accessory : .regular) }
                #endif
            }
            #if os(macOS)
            connection   // last: on the Mac itself it is always localhost
            #endif
        }
        .formStyle(.grouped)
        #if os(macOS)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)   // tall enough for every row, no scrolling
        .onAppear { syncCycle() }
        #endif
    }

    #if os(macOS)
    private func syncCycle() {
        Poller.shared.setCycle(
            enabled: !autoSwitch.isEmpty,
            mode: autoSwitch.isEmpty ? "balance" : autoSwitch,
            value: autoSwitch == "time" ? cycleMinutes : cycleCount,
            scope: balanceScope
        )
    }
    #endif
}

#if os(macOS)
/// The whole app at once: every window, the menu bar panel and Settings.
func applyAppearance(_ choice: String) {
    NSApplication.shared.appearance = choice.isEmpty ? nil : NSAppearance(named: choice == "dark" ? .darkAqua : .aqua)
}
#endif
