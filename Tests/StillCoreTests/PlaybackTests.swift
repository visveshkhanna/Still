import StillCore
import XCTest

@testable import Still

final class PlaybackTests: XCTestCase {
  func testShuffleRounds() {
    var deck = ThemeShuffle()
    let expected = Set(Theme.stories + [.brawl, .showdown])
    var previous: Theme?
    for _ in 0..<100 {
      var seen = Set<Theme>()
      for _ in expected {
        let next = deck.next()
        XCTAssertNotEqual(next, previous)
        XCTAssertTrue(seen.insert(next).inserted)
        previous = next
      }
      XCTAssertEqual(seen, expected)
    }
  }

  @MainActor func testDurations() async {
    for theme in Theme.allCases {
      let playback = Playback(selection: theme.rawValue)
      XCTAssertEqual(playback.clip.theme, theme)
      let length: Double
      switch theme {
      case .brawl: length = 14
      case .showdown: length = 9
      case .reel: length = 164
      default: length = 16
      }
      XCTAssertEqual(playback.clip.duration, length)
    }
  }

  @MainActor func testLiveTransition() async throws {
    try XCTSkipUnless(ProcessInfo.processInfo.environment["STILL_LIVE_TEST"] == "1")
    let shuffle = Playback(selection: "Random")
    let fixed = Playback(selection: Theme.chase.rawValue)
    let initial = shuffle.clip
    try await Task.sleep(for: .seconds(initial.duration + 0.5))
    XCTAssertNotEqual(initial.theme, shuffle.clip.theme)
    XCTAssertGreaterThan(shuffle.clip.start, initial.start)
    XCTAssertEqual(fixed.clip.theme, .chase)
  }
}
