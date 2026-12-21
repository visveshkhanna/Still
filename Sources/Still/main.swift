import AppKit
import StillCore
import SwiftUI

final class Cover: NSWindow {
  override var canBecomeKey: Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  private var status: NSStatusItem!
  private let fingerprint = TouchIDUnlock()
  private var playback: Playback?
  private var covers: [Cover] = []
  private var previous: NSRunningApplication?
  private var originalOptions: NSApplication.PresentationOptions = []
  private var activity: NSObjectProtocol?
  private var settings: NSWindow!
  private lazy var prefs = Preferences()

  func applicationDidFinishLaunching(_ notification: Notification) {
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    status.button?.title = "Still"
    let menu = NSMenu()
    menu.delegate = self
    menu.addItem(withTitle: "Start", action: #selector(start), keyEquivalent: "").target = self
    menu.addItem(withTitle: "Settings…", action: #selector(show), keyEquivalent: ",").target = self
    menu.addItem(.separator())
    menu.addItem(
      withTitle: "Quit Still", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    status.menu = menu
    let edit = NSMenu()
    for (name, action, key) in [
      ("Copy", "copy:", "c"), ("Paste", "paste:", "v"), ("Select All", "selectAll:", "a"),
    ] {
      edit.addItem(withTitle: name, action: NSSelectorFromString(action), keyEquivalent: key)
    }
    let bar = NSMenu()
    bar.addItem(withTitle: "Edit", action: nil, keyEquivalent: "").submenu = edit
    NSApp.mainMenu = bar
    // Let the system authentication dialog appear above the opaque covers.
    fingerprint.setPromptVisible = { [weak self] visible in
      self?.covers.forEach { $0.level = visible ? .modalPanel : .screenSaver }
    }
    prefs.bind()
    settings = NSWindow(
      contentViewController: NSHostingController(
        rootView: Settings(prefs: prefs) { [weak self] in self?.start() }))
    settings.styleMask = [.titled, .closable, .miniaturizable]
    settings.isReleasedWhenClosed = false
    settings.title = "Still Settings"
    settings.center()
    show()
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.items.first?.title = prefs.conflict ? "Start" : "Start     " + prefs.label
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    show()
    return true
  }

  @objc func show() {
    guard playback == nil else { return }
    NSApp.activate(ignoringOtherApps: true)
    settings?.makeKeyAndOrderFront(nil)
  }

  @objc func start() {
    guard playback == nil, !NSScreen.screens.isEmpty else { return }
    previous = NSWorkspace.shared.frontmostApplication
    originalOptions = NSApp.presentationOptions
    playback = Playback(selection: prefs.scene)
    settings.orderOut(nil)
    activity = ProcessInfo.processInfo.beginActivity(
      options: [.idleDisplaySleepDisabled, .idleSystemSleepDisabled],
      reason: "Still is showing the agent screen")
    NSApp.activate(ignoringOtherApps: true)
    NSApp.presentationOptions = [
      .hideDock, .hideMenuBar, .disableProcessSwitching, .disableHideApplication,
    ]
    showCovers()
  }

  private func showCovers() {
    guard let playback else { return }
    fingerprint.cancel()
    let old = covers
    covers = NSScreen.screens.map { screen in
      let window = Cover(
        contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
      window.level = .screenSaver
      window.collectionBehavior = [
        .canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle,
      ]
      window.backgroundColor = .black
      window.contentView = NSHostingView(
        rootView: Shield(
          playback: playback, fingerprint: fingerprint, allowTouchID: prefs.touchID,
          stored: prefs.phrase, puzzle: prefs.puzzle
        ) {
          [weak self] in
          self?.finish()
        })
      window.setFrame(screen.frame, display: true)
      window.orderFrontRegardless()
      return window
    }
    covers.first?.makeKey()
    old.forEach { $0.orderOut(nil) }
  }

  func applicationDidChangeScreenParameters(_ notification: Notification) { showCovers() }

  private func finish() {
    guard playback != nil else { return }
    fingerprint.cancel()
    playback = nil
    if let activity { ProcessInfo.processInfo.endActivity(activity) }
    activity = nil
    NSApp.presentationOptions = originalOptions
    covers.forEach { $0.orderOut(nil) }
    covers.removeAll()
    previous?.activate(options: [])
    previous = nil
  }
  func applicationWillTerminate(_ notification: Notification) { finish() }
}

MainActor.assumeIsolated {
  let app = NSApplication.shared
  let delegate = AppDelegate()
  app.delegate = delegate
  app.setActivationPolicy(.accessory)
  withExtendedLifetime(delegate) { app.run() }
}
