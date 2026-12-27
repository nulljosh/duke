// input click X Y | input key CODE [holdMs] | input text "STR" | input window: real HID events to the front app (Stardew runs fullscreen in front).
import Foundation
import CoreGraphics
let a = CommandLine.arguments
let src = CGEventSource(stateID: .hidSystemState)
func mouse(_ t: CGEventType, _ p: CGPoint) { CGEvent(mouseEventSource: src, mouseType: t, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap) }
func key(_ c: CGKeyCode, _ down: Bool, _ s: String? = nil) {
    guard let e = CGEvent(keyboardEventSource: src, virtualKey: c, keyDown: down) else { return }
    if let s = s { let u = Array(s.utf16); e.keyboardSetUnicodeString(stringLength: u.count, unicodeString: u) }
    e.post(tap: .cghidEventTap)
}
switch a[1] {
case "serve":  // "d CODE" / "u CODE" / "c X Y" lines on stdin, one long-lived source so held keys stay held
    while let line = readLine() {
        let p = line.split(separator: " ").map(String.init)
        if p.count == 2, let c = CGKeyCode(p[1]) { key(c, p[0] == "d") }
        if p.count == 3, p[0] == "m", let x = Double(p[1]), let y = Double(p[2]) { mouse(.mouseMoved, CGPoint(x: x, y: y)) }
        if p.count == 3, p[0] == "c", let x = Double(p[1]), let y = Double(p[2]) { let q = CGPoint(x: x, y: y); mouse(.mouseMoved, q); usleep(60_000); mouse(.leftMouseDown, q); usleep(80_000); mouse(.leftMouseUp, q) }
    }
case "click":
    let p = CGPoint(x: Double(a[2])!, y: Double(a[3])!)
    mouse(.mouseMoved, p); usleep(150_000); mouse(.leftMouseDown, p); usleep(90_000); mouse(.leftMouseUp, p)
case "key":
    let c = CGKeyCode(a[2])!; key(c, true); usleep(UInt32((a.count > 3 ? Int(a[3])! : 80) * 1000)); key(c, false)
case "text":
    for ch in a[2] { key(0, true, String(ch)); usleep(40_000); key(0, false, String(ch)); usleep(40_000) }
case "window":  // the id of the game's biggest window, for screencapture -l; nothing when it isn't open
    let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    let mine = all.filter { ($0[kCGWindowOwnerName as String] as? String ?? "").lowercased().contains("stardew") }
    let area = { (w: [String: Any]) -> Double in
        let b = w[kCGWindowBounds as String] as? [String: Double] ?? [:]
        return (b["Width"] ?? 0) * (b["Height"] ?? 0)
    }
    if let w = mine.max(by: { area($0) < area($1) }), let id = w[kCGWindowNumber as String] { print(id) }
default: break
}
