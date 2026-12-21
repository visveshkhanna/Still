import AppKit
import StillCore
import SwiftUI
import XCTest

@testable import Still

final class ScreenshotTests: XCTestCase {
  @MainActor func testCapture() async throws {
    guard let directory = ProcessInfo.processInfo.environment["STILL_SCREENSHOTS"] else {
      throw XCTSkip("Run scripts/screenshots.sh to capture the app views.")
    }
    let target = URL(fileURLWithPath: directory)
    let app = NSApplication.shared
    app.appearance = NSAppearance(named: .darkAqua)

    // Capture the same SwiftUI views used by the app, without covering the desktop.
    func save<V: View>(_ content: V, name: String) throws {
      let view = NSHostingView(
        rootView: content.background(Color(nsColor: .windowBackgroundColor)).environment(
          \.colorScheme, .dark))
      let window = NSWindow(
        contentRect: CGRect(origin: .zero, size: view.fittingSize), styleMask: .borderless,
        backing: .buffered, defer: false)
      window.backgroundColor = .windowBackgroundColor
      window.contentView = view
      view.layoutSubtreeIfNeeded()
      window.display()
      CATransaction.flush()
      view.displayIfNeeded()
      let bitmap = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
      if name == "settings", let layer = view.layer,
        let context = NSGraphicsContext(bitmapImageRep: bitmap)?.cgContext
      {
        context.translateBy(x: 0, y: view.bounds.height)
        context.scaleBy(x: 1, y: -1)
        layer.render(in: context)
      } else {
        view.cacheDisplay(in: view.bounds, to: bitmap)
      }
      let jpeg = try XCTUnwrap(
        bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.88]))
      try jpeg.write(to: target.appendingPathComponent(name + ".jpg"))
    }

    for (theme, time, name) in [
      (Theme.reel, 1.0, "reel"), (.drive, 4.5, "drive"), (.outage, 7.8, "outage"),
      (.chase, 4.8, "chase"), (.alien, 5.2, "alien"),
    ] {
      let player = Playback(selection: theme.rawValue, startedAt: Date().addingTimeInterval(-time))
      try save(
        Shield(
          playback: player, fingerprint: TouchIDUnlock(), allowTouchID: false, stored: Data(),
          puzzle: true, finish: {}
        ).frame(
          width: 1280, height: 720), name: name)
    }
    try save(Settings(prefs: Preferences(), start: {}), name: "settings")
  }
}
