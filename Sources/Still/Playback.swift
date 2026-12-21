import StillCore
import SwiftUI

/// Story Reel is itself a playlist. Shuffle its individual stories alongside the fights.
struct ThemeShuffle {
  static let pool = Theme.allCases.filter { $0 != .reel }
  private var remaining: [Theme] = []
  private var previous: Theme?

  mutating func next() -> Theme {
    if remaining.isEmpty {
      remaining = Self.pool.shuffled()
      if remaining.last == previous && remaining.count > 1 {
        remaining.swapAt(0, remaining.count - 1)
      }
    }
    let theme = remaining.removeLast()
    previous = theme
    return theme
  }
}

@MainActor final class Playback: ObservableObject {
  struct Clip {
    let theme: Theme
    let start: Date
    var duration: TimeInterval {
      Fight.of(theme)?.period ?? (theme == .reel ? Stories.reelLength : Stories.length)
    }
  }
  @Published private(set) var clip: Clip
  private var shuffle: ThemeShuffle?
  private var timer: Task<Void, Never>?

  init(selection: String, startedAt: Date = Date()) {
    if let fixed = Theme(rawValue: selection) {
      clip = Clip(theme: fixed, start: startedAt)
      return
    }
    var deck = ThemeShuffle()
    clip = Clip(theme: deck.next(), start: Date())
    shuffle = deck
    schedule()
  }

  private func schedule() {
    let delay = clip.duration
    timer = Task { [weak self] in
      do { try await Task.sleep(for: .seconds(delay)) } catch { return }
      guard let self, let next = self.shuffle?.next() else { return }
      self.clip = Clip(theme: next, start: Date())
      self.schedule()
    }
  }

  deinit { timer?.cancel() }
}

struct PlaybackView: View {
  @ObservedObject var playback: Playback
  var body: some View {
    SceneView(theme: playback.clip.theme, startedAt: playback.clip.start)
  }
}

struct ThemePreview: View {
  @StateObject private var playback: Playback
  init(selection: String) {
    _playback = StateObject(wrappedValue: Playback(selection: selection))
  }
  var body: some View { PlaybackView(playback: playback) }
}
