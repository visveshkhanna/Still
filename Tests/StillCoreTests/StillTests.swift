import StillCore
import SwiftUI
import XCTest

@testable import Still

final class StillTests: XCTestCase {
  func testMotion() {
    XCTAssertEqual(PlushMotion(time: 5.2 * 0.96).blink, 0.1, accuracy: 0.001)
    XCTAssertEqual(PlushMotion(time: 0).blink, 1)
    XCTAssertEqual(Headline.lift(0, at: 0.4), 1, accuracy: 0.001)
    XCTAssertEqual(Headline.lift(6, at: 0.4), 0)
    XCTAssertEqual(Headline.lift(6, at: 1.78), 1, accuracy: 0.001)
    XCTAssertEqual(Headline.lift(6, at: 4), 0)
  }

  @MainActor func testSprites() throws {
    XCTAssertEqual(Set(PlushAssets.images.keys), Set(PlushAssets.bodies + PlushAssets.eyes))
    let frames = try [0.0, 0.585].map { time in
      let stage = PlushStage(sample: time).frame(width: 800, height: 450)
      let image = try XCTUnwrap(ImageRenderer(content: stage).cgImage)
      if let folder = ProcessInfo.processInfo.environment["STILL_RENDER_DIR"] {
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(
          to: URL(fileURLWithPath: folder).appendingPathComponent("hop-\(time).png"))
      }
      return try XCTUnwrap(
        NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
    }
    XCTAssertNotEqual(frames.first, frames.last)
  }

  @MainActor func testDistinctThemeMotion() throws {
    var renders = Set<Data>()
    for theme in Theme.allCases {
      let stage = PlushStage(theme: theme, sample: 0.905).frame(width: 800, height: 450)
      let image = try XCTUnwrap(ImageRenderer(content: stage).cgImage)
      let png = try XCTUnwrap(
        NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
      renders.insert(png)
      if let folder = ProcessInfo.processInfo.environment["STILL_RENDER_DIR"] {
        try png.write(
          to: URL(fileURLWithPath: folder).appendingPathComponent("jump-\(theme.rawValue).png"))
      }
    }
    XCTAssertEqual(renders.count, Theme.allCases.count)
  }

  @MainActor func testStoryReel() throws {
    XCTAssertEqual(Prop.images.count, 27)
    func frame(_ theme: Theme, _ time: Double) throws -> Data {
      let stage = PlushStage(theme: theme, sample: time).frame(width: 480, height: 270).background(
        .black)
      let image = try XCTUnwrap(ImageRenderer(content: stage).cgImage)
      return try XCTUnwrap(
        NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
    }
    XCTAssertEqual(Stories.cue(.reel, 0).scene, .reel)
    XCTAssertEqual(Stories.cue(.reel, Stories.intro).scene, .alien)
    XCTAssertEqual(Stories.cue(.reel, Stories.reelLength).scene, .reel)
    XCTAssertNotEqual(try frame(.reel, 0), try frame(.chase, 0))
    XCTAssertEqual(Stories.cue(.chase, Stories.length).scene, .chase)
    for (i, theme) in Theme.stories.enumerated() {
      let a = try frame(theme, 5.5)
      let b = try frame(theme, 10.5)
      XCTAssertNotEqual(a, b)
      let cue = Stories.cue(.reel, Stories.intro + Double(i) * Stories.length + 5.5)
      XCTAssertEqual(cue.scene, theme)
      XCTAssertEqual(cue.time, 5.5)
      XCTAssertFalse(cue.alternate)
      let repeatCue = Stories.cue(
        .reel, Stories.reelLength + Stories.intro + Double(i) * Stories.length)
      XCTAssertEqual(repeatCue.scene, theme)
      XCTAssertTrue(repeatCue.alternate)
      XCTAssertEqual(repeatCue.time, 0)
      if let folder = ProcessInfo.processInfo.environment["STILL_RENDER_DIR"] {
        for time in [2.5, 5.5, 8.5, 10.5, 13.5] {
          try frame(theme, time).write(
            to: URL(fileURLWithPath: folder).appendingPathComponent("s-\(i)-\(time).png"))
        }
      }
    }
  }

  func testFightLoops() throws {
    for theme in [Theme.brawl, .showdown] {
      let fight = try XCTUnwrap(Fight.of(theme))
      for i in 0..<5 {
        let start = fight.fighter(i, at: 0)
        let end = fight.fighter(i, at: fight.period - 0.001)
        XCTAssertEqual(start.slot, end.slot, accuracy: 0.02)
        XCTAssertEqual(start.height, end.height, accuracy: 0.02)
        XCTAssertFalse(end.knocked)
      }
      for shot in fight.shots {
        XCTAssertFalse(fight.fighter(shot.from, at: shot.time).dropped)
        XCTAssertTrue(fight.armed(shot.from, shot.time))
      }
    }
    XCTAssertTrue(Fight.brawl.fighter(2, at: 5).knocked)
    XCTAssertTrue(Fight.showdown.fighter(4, at: 6).knocked)
  }

  @MainActor func testFightFrames() throws {
    guard let folder = ProcessInfo.processInfo.environment["STILL_RENDER_DIR"] else { return }
    for theme in [Theme.brawl, .showdown] {
      for time in stride(from: 0.0, to: Fight.of(theme)!.period, by: 0.35) {
        let view = ZStack {
          Color.black
          PlushStage(theme: theme, sample: time)
        }.frame(width: 960, height: 540)
        let image = try XCTUnwrap(ImageRenderer(content: view).cgImage)
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(
          to: URL(fileURLWithPath: folder).appendingPathComponent(
            String(format: "fight-%@-%05.2f.png", theme.rawValue, time)))
      }
    }
  }

  func testThemeMigration() {
    for name in [
      "Plush Parade", "Ocean Swell", "Ripple Jump", "Dance Party", "Focus Mode", "Night Shift",
    ] {
      XCTAssertNil(Theme(rawValue: name))
      XCTAssertEqual(Theme.selection(name), Theme.reel.rawValue)
    }
    XCTAssertEqual(Theme.selection("Random"), "Random")
    for theme in Theme.allCases { XCTAssertEqual(Theme.selection(theme.rawValue), theme.rawValue) }
  }

  func testPhrase() throws {
    let hash = try XCTUnwrap(Phrase.digest("goose 🪿", salt: Array(0..<16)))
    XCTAssertTrue(Phrase.matches("goose 🪿", stored: hash))
    XCTAssertFalse(Phrase.matches("duck", stored: hash))
  }

  @MainActor func testThemes() async {
    for theme in Theme.allCases {
      let view = SceneView(theme: theme).overlay { GrainGlass() }.frame(width: 960, height: 540)
      guard let image = ImageRenderer(content: view).cgImage else {
        XCTFail("Missing render")
        continue
      }
      if let folder = ProcessInfo.processInfo.environment["STILL_RENDER_DIR"] {
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(
          to: URL(fileURLWithPath: folder).appendingPathComponent(theme.rawValue + ".png"))
      }
    }
  }
}
