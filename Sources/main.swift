import AppKit
import SwiftUI

final class Delegate: NSObject, NSApplicationDelegate {
  let s = Studio()
  var window: NSWindow!
  @objc func choose() { s.choose() }
  func applicationDidFinishLaunching(_ note: Notification) {
    let menu = NSMenu()
    let appMenu = NSMenu()
    let item = NSMenuItem()
    item.submenu = appMenu
    menu.addItem(item)
    appMenu.addItem(
      withTitle: "About Stemglass",
      action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
    appMenu.addItem(.separator())
    appMenu.addItem(withTitle: "Open Song…", action: #selector(choose), keyEquivalent: "o").target =
      self
    appMenu.addItem(
      withTitle: "Hide Stemglass", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
    appMenu.addItem(
      withTitle: "Quit Stemglass", action: #selector(NSApplication.terminate(_:)),
      keyEquivalent: "q")
    NSApp.mainMenu = menu
    let host = NSHostingView(rootView: Panel(s: s))
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 700, height: 615),
      styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered,
      defer: false)
    window.title = "Stemglass"
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.isMovableByWindowBackground = true
    window.isReleasedWhenClosed = false
    window.appearance = NSAppearance(named: .darkAqua)
    window.contentView = host
    window.setContentSize(host.fittingSize)
    window.center()
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
    #if QA
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { self.check() }
    #endif
  }
  func application(_ application: NSApplication, open urls: [URL]) {
    if let u = urls.first { s.use(u) }
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    if s.busy {
      s.quitting = true
      s.cancel()
      return .terminateLater
    }
    return .terminateNow
  }
}
let app = NSApplication.shared
let delegate = Delegate()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
