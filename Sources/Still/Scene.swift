import StillCore
import SwiftUI

extension View {
  @ViewBuilder fileprivate func stillGlass() -> some View {
    if #available(macOS 26, *) {
      glassEffect(.regular.interactive(), in: Capsule())
    } else {
      background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.3)))
    }
  }
}

struct Headline: View {
  let size: CGFloat
  var sample: Double? = nil
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var start = Date()

  static func lift(_ index: Int, at time: Double) -> Double {
    let phase = time.truncatingRemainder(dividingBy: 8) - Double(index) * 0.23
    guard phase > 0, phase < 0.8 else { return 0 }
    return (1 - cos(phase * 2 * .pi / 0.8)) / 2
  }

  private func line(_ words: [String], first: Int, time: Double) -> some View {
    HStack(spacing: size * 0.22) {
      ForEach(words.indices, id: \.self) { i in
        Text(words[i]).offset(y: -size * 0.085 * Self.lift(first + i, at: time))
      }
    }
  }

  var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 30, paused: reduce || sample != nil)) { tick in
      let time = sample ?? (reduce ? 0 : tick.date.timeIntervalSince(start))
      VStack(spacing: 0) {
        line(["Agents", "are", "working."], first: 0, time: time)
        line(["Please", "do", "not", "disturb."], first: 3, time: time)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Agents are working. Please do not disturb.")
  }
}

struct SceneView: View {
  let theme: Theme
  var startedAt: Date? = nil
  var sample: Double? = nil

  var body: some View {
    GeometryReader { geo in
      let w = geo.size.width
      let h = geo.size.height
      let typeSize = min(w * 0.055, h * 0.09)
      ZStack(alignment: .bottom) {
        Color.black
        PlushStage(theme: theme, startedAt: startedAt, sample: sample).id(theme)
      }.frame(width: w, height: h, alignment: .bottom).clipped()
        .overlay {
          Headline(size: typeSize, sample: sample)
            .font(.system(size: typeSize, weight: .semibold))
            .tracking(-0.014 * typeSize)
            .foregroundStyle(.white)
            .lineLimit(1).minimumScaleFactor(0.7)
            .position(x: w / 2, y: h * 0.18)
        }
        .contentShape(Rectangle())
    }
  }
}

struct Shield: View {
  let playback: Playback
  @ObservedObject var fingerprint: TouchIDUnlock
  let allowTouchID: Bool
  let stored: Data
  let puzzle: Bool
  let finish: () -> Void
  @State private var open = false
  @State private var verified = false
  @State private var input = ""
  @State private var wrong = false
  @State private var game = Game()
  @FocusState private var typing: Bool
  var body: some View {
    ZStack {
      PlaybackView(playback: playback)
        .contentShape(Rectangle())
        .onTapGesture { beginUnlock() }
      if !open {
        if !fingerprint.pending {
          Button(action: beginUnlock) {
            Label("Unlock", systemImage: "lock.open")
              .font(.system(size: 15, weight: .medium))
              .padding(.horizontal, 21).padding(.vertical, 12)
              .foregroundStyle(.white)
              .stillGlass()
          }.buttonStyle(.plain).keyboardShortcut(.defaultAction)
            .padding(24)
            .frame(
              maxWidth: .infinity, maxHeight: .infinity,
              alignment: .topTrailing
            )
            .environment(\.colorScheme, .dark)
        }
      } else {
        Color.black.opacity(0.45).onTapGesture { reset() }
        VStack(spacing: 18) {
          if allowTouchID && !verified {
            Button {
              typing = false
              fingerprint.start(using: SystemFingerprint(), finish: finish)
            } label: {
              Label(
                fingerprint.pending ? "Waiting for Touch ID…" : "Use Touch ID",
                systemImage: "touchid")
            }.controlSize(.large).buttonStyle(.borderedProminent).disabled(fingerprint.pending)
            if let message = fingerprint.message {
              Text(message).font(.callout).multilineTextAlignment(.center)
            }
            Divider()
          }
          if fingerprint.pending {
            Text("Cancel the Touch ID prompt to use your usual method.").font(.callout)
          } else if !stored.isEmpty && !verified {
            Text("Enter your unlock phrase").font(.title2.bold())
            SecureField("Your Still phrase", text: $input).focused($typing)
              .onAppear { typing = true }.onSubmit { check() }
            if wrong { Text("Incorrect phrase. Please try again.") }
            Button("Continue") { check() }.buttonStyle(.borderedProminent)
          } else {
            Text("Complete the sequence").font(.title.bold())
            Text("Select 1 through 6 in order. A mistake resets the sequence.")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 14) {
              ForEach(0..<6) { cell in
                let rank = game.order.firstIndex(of: cell)!
                Button {
                  if game.visit(cell) { finish() }
                } label: {
                  Text(rank < game.progress ? "✓" : String(rank + 1))
                    .font(.title2.bold()).frame(width: 88, height: 56)
                    .background(
                      Color.primary.opacity(rank < game.progress ? 0.08 : 0.19),
                      in: RoundedRectangle(cornerRadius: 14)
                    )
                    .foregroundStyle(.white)
                }.buttonStyle(.plain)
              }
            }
          }
          Button("Cancel") { reset() }.keyboardShortcut(.cancelAction)
        }.frame(width: 340).padding(30).background(
          .regularMaterial, in: RoundedRectangle(cornerRadius: 24))
      }
    }.environment(\.colorScheme, .dark).ignoresSafeArea()
  }
  func beginUnlock() {
    guard !open, !fingerprint.pending else { return }
    open = true
    if allowTouchID {
      fingerprint.start(using: SystemFingerprint(), finish: finish)
    }
  }

  func check() {
    guard Phrase.matches(input, stored: stored) else {
      input = ""
      wrong = true
      return
    }
    input = ""
    if puzzle { verified = true } else { finish() }
  }
  func reset() {
    fingerprint.cancel()
    open = false
    verified = false
    input = ""
    wrong = false
    game = Game()
  }
}
