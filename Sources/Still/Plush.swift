import StillCore
import SwiftUI

// OpenBot plush assets and motion timings. See ThirdParty/OpenBot.
enum PlushAssets {
  static func url(_ name: String, _ ext: String) -> URL? {
    Bundle.main.url(forResource: name, withExtension: ext)
      ?? Bundle.module.url(forResource: name, withExtension: ext)
  }

  static let bodies = ["losange", "triangle", "nuage", "capsule", "cercle"]
  static let eyes = ["eye-left", "eye-right"]
  static let images = Dictionary(
    uniqueKeysWithValues: (bodies + eyes).compactMap {
      name -> (String, NSImage)? in
      guard let file = url(name, "webp"), let image = NSImage(contentsOf: file) else { return nil }
      return (name, image)
    })
}

struct PlushMotion {
  let time: Double

  private func phase(_ period: Double) -> Double {
    let cycles = time / period
    return cycles - floor(cycles)
  }

  private func ease(_ value: Double) -> Double {
    (1 - cos(.pi * min(1, max(0, value)))) / 2
  }

  var breath: Double { (1 - cos(phase(3.2) * 2 * .pi)) / 2 }
  var blink: Double {
    let p = phase(5.2)
    return 1 - 0.90 * (ease((p - 0.93) / 0.03) - ease((p - 0.96) / 0.04))
  }
  var gaze: Double {
    let p = phase(6)
    return -ease((p - 0.28) / 0.06) + 2 * ease((p - 0.5) / 0.08) - ease((p - 0.78) / 0.08)
  }

}

enum PlushPainter {
  enum Face {
    case open(gaze: Double, blink: Double, wink: Double)
    case squint
    case knockedOut
  }

  static let tints: [(Float, Float, Float)] = [
    (1.55, 0.35, 0.86), (1.60, 1.12, 0.22), (1.22, 0.88, 1.54), (0.29, 1.49, 1.18),
    (0.36, 0.91, 1.65),
  ]
  static let fur: [Color] = [
    Color(red: 0.93, green: 0.33, blue: 0.62), Color(red: 0.98, green: 0.78, blue: 0.26),
    Color(red: 0.76, green: 0.62, blue: 0.93), Color(red: 0.27, green: 0.85, blue: 0.70),
    Color(red: 0.28, green: 0.56, blue: 0.96),
  ]
  static let felt = Color(red: 0.95, green: 0.92, blue: 0.86)

  static func draw(
    _ ctx: GraphicsContext, index i: Int, size d: CGFloat, at p: CGPoint, tilt: Double,
    squash: Double, face: Face, flash: Double = 0
  ) {
    guard let body = PlushAssets.images[PlushAssets.bodies[i]] else { return }
    var c = ctx
    c.translateBy(x: p.x, y: p.y + d * 0.045 * squash)
    c.rotate(by: .degrees(tilt))
    c.scaleBy(x: 1 + 0.07 * squash, y: 1 - 0.10 * squash)
    let rect = CGRect(x: -d / 2, y: -d / 2, width: d, height: d)
    // Colour the neutral fur separately from the cream felt eyes.
    let boost = Float(1 + 0.7 * flash)
    var matrix = ColorMatrix()
    matrix.r1 = tints[i].0 * boost
    matrix.g2 = tints[i].1 * boost
    matrix.b3 = tints[i].2 * boost
    var fur = c
    fur.addFilter(.colorMatrix(matrix))
    fur.draw(Image(nsImage: body), in: rect)
    c.translateBy(x: 0, y: i == 1 ? d * 0.095 : i == 2 ? d * 0.045 : 0)
    c.scaleBy(x: 0.83, y: 0.83)
    switch face {
    case .open(let gaze, let blink, let wink):
      for (side, eye) in PlushAssets.eyes.enumerated() {
        guard let image = PlushAssets.images[eye] else { continue }
        var f = c
        let pivot = -d * 0.019
        f.translateBy(x: d * gaze * 0.043, y: pivot - d * gaze * 0.012)
        f.scaleBy(x: 1, y: blink * (side == 0 ? 1 - 0.9 * pow(wink, 4) : 1))
        f.translateBy(x: 0, y: -pivot)
        f.draw(Image(nsImage: image), in: rect)
      }
    case .squint, .knockedOut:
      let knocked = if case .knockedOut = face { true } else { false }
      let r = d * 0.045
      for side in [-1.0, 1.0] {
        let e = CGPoint(x: side * d * 0.143, y: -d * 0.02)
        var path = Path()
        if knocked {
          path.move(to: CGPoint(x: e.x - r, y: e.y - r))
          path.addLine(to: CGPoint(x: e.x + r, y: e.y + r))
          path.move(to: CGPoint(x: e.x + r, y: e.y - r))
          path.addLine(to: CGPoint(x: e.x - r, y: e.y + r))
        } else {
          path.move(to: CGPoint(x: e.x - side * r, y: e.y - r))
          path.addLine(to: CGPoint(x: e.x + side * r * 0.9, y: e.y))
          path.addLine(to: CGPoint(x: e.x - side * r, y: e.y + r))
        }
        c.stroke(
          path, with: .color(felt),
          style: StrokeStyle(lineWidth: d * 0.036, lineCap: .round, lineJoin: .round))
      }
    }
  }
}

struct PlushStage: View {
  var theme: Theme = .reel
  var startedAt: Date? = nil
  var sample: Double? = nil
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var start = Date()

  var body: some View {
    TimelineView(.animation(minimumInterval: 1 / 30, paused: reduce || sample != nil)) { tick in
      let t = sample ?? (reduce ? 0 : max(0, tick.date.timeIntervalSince(startedAt ?? start)))
      Canvas { ctx, size in
        if theme == .reel || Theme.stories.contains(theme) {
          Stories.render(
            ctx, size, theme, sample ?? (reduce ? (theme == .reel ? 1.5 : 5.5) : max(0, t)))
          return
        }
        if let fight = Fight.of(theme) {
          FightPainter.draw(ctx, size: size, fight: fight, time: t)
          return
        }
      }
    }.accessibilityHidden(true)
  }
}
