import StillCore
import SwiftUI

enum Prop: Int, CaseIterable {
  case racer, patrol, mint, laptop, fire, extinguisher, safe, vault, cookie
  case red, blue, belt, ufo, bug, net, cyan, orange, slice
  case shades, hat, mask, helmet, explorer, chef, palm, moon, cone

  // Each atlas contains nine isolated, transparent felt props.
  static let images: [Prop: NSImage] = {
    var images = [Prop: NSImage]()
    for (page, name) in ["street", "play", "kit"].enumerated() {
      guard let url = PlushAssets.url(name, "png"),
        let sheet = NSImage(contentsOf: url)?.cgImage(
          forProposedRect: nil, context: nil, hints: nil)
      else { continue }
      let d = sheet.width / 3
      for n in 0..<9 {
        guard let key = Prop(rawValue: page * 9 + n) else { continue }
        var cell = CGRect(x: n % 3 * d, y: n / 3 * d, width: d, height: d)
        // The adjacent pizza crust and portal rims extend slightly above their cells.
        if key == .net || key == .ufo { cell.size.height -= 17 }
        if let sprite = sheet.cropping(to: cell) {
          images[key] = NSImage(cgImage: sprite, size: cell.size)
        }
      }
    }
    return images
  }()
}

// One 1000 by 560 stage. Keep the top 175 points clear for the native headline.
struct Stories {
  let c: GraphicsContext
  let t: Double
  static let length = 16.0
  static let intro = 4.0
  static let reelLength = intro + Double(Theme.stories.count) * length
  static func cue(_ theme: Theme, _ elapsed: Double) -> (
    scene: Theme, time: Double, alternate: Bool
  ) {
    if theme != .reel {
      return (
        theme, elapsed.truncatingRemainder(dividingBy: length),
        Int(elapsed / length).isMultiple(of: 2) == false
      )
    }
    let position = elapsed.truncatingRemainder(dividingBy: reelLength)
    let alternate = !Int(elapsed / reelLength).isMultiple(of: 2)
    guard position >= intro else { return (.reel, position, alternate) }
    let timeline = position - intro
    return (
      Theme.stories[Int(timeline / length)], timeline.truncatingRemainder(dividingBy: length),
      alternate
    )
  }

  static func render(_ context: GraphicsContext, _ size: CGSize, _ theme: Theme, _ elapsed: Double)
  {
    let (scene, time, alternate) = cue(theme, elapsed)
    var g = context
    let s = min(size.width / 1000, size.height / 560)
    g.translateBy(x: (size.width - 1000 * s) / 2, y: (size.height - 560 * s) * 0.78)
    g.scaleBy(x: s, y: s)
    g.clip(to: Path(CGRect(x: 0, y: 175, width: 1000, height: 385)))
    // Push in on the action without moving the headline or glass.
    let closeup: (Double, Double)?
    switch scene {
    case .boxing: closeup = (9.85, 2.3)
    case .pizza: closeup = (6.6, 2.6)
    case .heist: closeup = (7.1, 2.9)
    case .outage: closeup = (5.8, 3.3)
    default: closeup = nil
    }
    if let (peak, span) = closeup {
      let zoom = 1 + 0.09 * (1 + cos(.pi * min(1, abs(time - peak) / span)))
      g.translateBy(x: 500, y: 398)
      g.scaleBy(x: zoom, y: zoom)
      g.translateBy(x: -500, y: -398)
    }
    // Cut through black between takes. The first scene appears immediately.
    let duration = scene == .reel ? intro : length
    g.opacity = min(1, (duration - time) * 2, elapsed == time ? 1 : time * 2)
    let stage = Stories(c: g, t: time)
    switch scene {
    case .reel: stage.castIntro()
    case .chase: stage.road(false)
    case .drive: stage.road(true)
    case .outage: stage.outage()
    case .heist: stage.heist(alternate)
    case .boxing: stage.boxing()
    case .alien: stage.alien()
    case .bugs: stage.bugs()
    case .portals: stage.portals()
    case .swarm: stage.swarm()
    case .pizza: stage.pizza(alternate)
    default: break
    }
  }

  // A cast call exclusive to the reel. Each plush tosses a prop from its story.
  func castIntro() {
    let hats: [Prop] = [.mask, .helmet, .chef, .shades, .explorer]
    let props: [Prop] = [.cookie, .laptop, .slice, .red, .bug]
    for i in 0..<5 {
      let n = Double(i)
      let x = 124 + 188 * n
      let hop = arc(0.24 * n, 0.74)
      let toss = arc(0.24 * n + 0.24, 1.18)
      let y = 422 - 43 * hop + (i == 3 ? 22.0 : 0.0)
      let tilt = (2 - n) * 4 + 9 * sin(t * 4 + n)
      actor(i, x, y, 178, tilt, hats[i], look: sin(2 * t))
      prop(
        props[i], x + 62 - 46 * toss, y + 56 - 213 * toss, 86, 360 * progress(0.24 * n + 0.24, 1.18)
      )
    }
  }

  func progress(_ start: Double, _ duration: Double) -> Double {
    min(1, max(0, (t - start) / duration))
  }
  func ease(_ start: Double, _ duration: Double) -> Double {
    let x = progress(start, duration)
    return x * x * (3 - 2 * x)
  }
  func arc(_ start: Double, _ duration: Double) -> Double {
    let x = progress(start, duration)
    return 4 * x * (1 - x)
  }
  func pulse(_ start: Double, _ end: Double) -> Double { ease(start, 0.25) - ease(end, 0.25) }
  func prop(
    _ item: Prop, _ x: Double, _ y: Double, _ d: Double, _ angle: Double = 0, flip: Bool = false
  ) {
    guard d > 0.5, let image = Prop.images[item] else { return }
    var g = c
    g.translateBy(x: x, y: y)
    g.rotate(by: .degrees(angle))
    if flip { g.scaleBy(x: -1, y: 1) }
    g.draw(Image(nsImage: image), in: CGRect(x: -d / 2, y: -d / 2, width: d, height: d))
  }
  func actor(
    _ i: Int, _ x: Double, _ y: Double, _ d: Double, _ tilt: Double = 0, _ gear: Prop? = nil,
    face: PlushPainter.Face? = nil, look: Double? = nil
  ) {
    guard d > 1 else { return }
    var g = c
    let idle = PlushMotion(time: t + Double(i) * 0.87)
    g.translateBy(x: x, y: y + d * 0.016 * idle.breath)
    g.rotate(by: .degrees(tilt))
    let expression = face ?? .open(gaze: look ?? (x < 500 ? 1 : -1), blink: idle.blink, wink: 0)
    PlushPainter.draw(
      g, index: i, size: d, at: .zero, tilt: 0, squash: idle.breath * 0.28, face: expression)
    guard let gear else { return }
    let onFace = gear == .mask || gear == .shades
    let offset =
      onFace ? [-0.042, 0.055, 0.0, -0.042, -0.042][i] : -[0.39, 0.40, 0.36, 0.27, 0.42][i]
    Stories(c: g, t: t).prop(gear, 0, d * offset, d * (onFace ? 0.62 : 0.55))
  }

  func thread(
    _ x: Double, _ y: Double, _ endX: Double, _ endY: Double, _ color: Color, _ width: Double
  ) {
    var p = Path()
    p.move(to: CGPoint(x: x, y: y))
    p.addLine(to: CGPoint(x: endX, y: endY))
    c.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    c.stroke(
      p, with: .color(.white.opacity(0.52)),
      style: StrokeStyle(lineWidth: width * 0.19, dash: [width * 0.7, width * 0.6]))
  }
  func fluff(_ x: Double, _ y: Double, _ start: Double, _ color: Color = .white) {
    let u = progress(start, 0.85)
    guard u > 0 && u < 1 else { return }
    for j in 0..<20 {
      let a = Double(j) * 2.4
      let r = (75 + Double(j % 4) * 23) * u
      let d = (1 - u) * 16
      let rect = CGRect(
        x: x + r * cos(a), y: y + r * sin(a) - 160 * u + 215 * u * u, width: d, height: d)
      c.fill(Path(ellipseIn: rect), with: .color(color.opacity(1 - u)))
    }
  }

  func road(_ night: Bool) {
    let speed = night ? 130.0 : 350.0
    if night { prop(.moon, 811, 259, 115, -12) }
    for i in 0..<6 {
      let x = 1240 - (Double(i) * 248 + t * speed * 0.46).truncatingRemainder(dividingBy: 1488)
      prop(.palm, x, 355, i % 2 == 0 ? 219 : 144)
    }
    for i in 0..<9 {
      let x = 1080 - (Double(i) * 140 + t * speed).truncatingRemainder(dividingBy: 1260)
      thread(x, 515, x + 62, 515, .white.opacity(0.5), 6)
    }
    let dodge = arc(4.2, 1.2) + arc(10.2, 1.2)
    let x = night ? 500 + 104 * sin(t * 0.52) : 600 + 130 * sin(t * 0.91) + 650 * ease(13.8, 1.9)
    let y = (night ? 394.0 : 430.0) + 3 * sin(t * 10) - (night ? 0 : 97 * dodge)
    let width = night ? 535.0 : 355.0
    if !night {
      let police = x - 377 - 64 * cos(t * 1.35) - 170 * ease(9, 2)
      prop(.patrol, police, 431 + 2 * sin(11 * t), 302, 3 * sin(4 * t))
      for hit in [4.8, 10.8] {
        let cx = x - (t - hit) * 390
        if cx > -70 && cx < 1080 {
          prop(.cone, cx, 476 - 150 * arc(hit + 0.82, 0.94), 83, progress(hit + 0.82, 1.15) * 570)
        }
        fluff(police + 103, 468, hit + 0.86)
      }
    }
    let pitch = night ? 1.5 * sin(t * 2) : -14 * sin((t - 4.2) * 5.236) * dodge
    var car = c
    car.translateBy(x: x, y: y)
    car.rotate(by: .degrees(pitch))
    let s = Stories(c: car, t: t)
    if night { s.actor(0, -width * 0.225, -width * 0.15, width * 0.25, -9, .hat) }
    s.actor(night ? 2 : 1, -width * 0.064, -width * 0.161, width * 0.273, 4 * sin(t * 4), .shades)
    s.prop(night ? .mint : .racer, 0, 0, width)
  }

  func outage() {
    let alarm = pulse(2.7, 9.6)
    let rescue = ease(4, 2.5) - ease(11.5, 2)
    let panic = alarm * abs(sin(t * 6))
    actor(
      2, 500 - 175 * ease(2.6, 0.8), 402 - 65 * panic, 179, 14 * panic, .helmet,
      face: alarm > 0.4 ? .squint : nil)
    actor(0, 150 + 42 * sin(3 * t) * alarm, 435 - 62 * panic, 152, -15 * panic)
    actor(4, 1080 - 305 * rescue, 423 - 13 * abs(sin(t * 7)), 165, -8, .helmet)
    prop(.extinguisher, 1017 - 306 * rescue, 452, 121, -18)
    prop(.laptop, 500, 461, 195)
    let fire = (ease(2, 3) - ease(8, 1.8)) + 0.65 * ease(13, 1)
    prop(.fire, 490, 365, fire * (182 + 17 * sin(17 * t)), 6 * sin(11 * t))
    if t > 6.6 && t < 10 {
      for i in 0..<36 {
        let u = (t * 2.3 + Double(i) / 36).truncatingRemainder(dividingBy: 1)
        let y = 405 - 225 * u + 186 * u * u + sin(Double(i) * 45) * u * 46
        c.fill(
          Path(ellipseIn: CGRect(x: 696 - 243 * u, y: y, width: 10 + 11 * u, height: 10 + 11 * u)),
          with: .color(.white.opacity(0.82)))
      }
    }
    fluff(500, 368, 9.3)
    let snack = ease(11.5, 1.1)
    prop(.slice, 499, 318 + 58 * (1 - snack), 96 * snack, 8 * sin(3 * t))
  }

  func heist(_ alternate: Bool) {
    let drop = ease(0, 3) - ease(11, 3.8)
    let x = 315 + 85 * sin(t * 1.8) * drop + 97 * ease(4, 2)
    let y = 96 + 294 * drop - 70 * arc(3.4, 1.6)
    let open = t >= 6.4
    prop(open ? .vault : .safe, 675, 412, 235)
    if !open {
      for i in 0..<3 {
        let h = 348 + Double(i) * 49
        thread(545, h, 815, h + 21 * sin(t * 2 + Double(i)), .red, 5)
      }
    }
    thread(322, 175, x, y, .gray, 7)
    actor(2, x, y, 151, 13 * sin(t * 1.8), .mask)
    actor(3, 151, 458 - 65 * arc(8, 1.1), 166, 8, .mask)
    if open {
      let u = ease(7.3, 1.3)
      prop(
        alternate ? .slice : .cookie, 639 + (x + 44 - 639) * u,
        413 + (y + 49 - 413) * u - 108 * arc(7.3, 1.3), 94, 360 * u)
      fluff(643, 415, 6.4, .yellow)
    }
    if t > 11 { actor(4, 888, 604 - 170 * ease(11, 1.5), 147, -9, .helmet) }
  }
}

extension Stories {
  func boxing() {
    for i in 0..<3 {
      let y = 363.0 + Double(i) * 64
      thread(82, y, 918, y, i == 0 ? .red : i == 1 ? .white : .blue, 10)
    }
    thread(82, 316, 82, 519, .red, 24)
    thread(918, 316, 918, 519, .blue, 24)
    let left = arc(2, 0.65) + arc(5, 0.74) + arc(9.5, 0.9)
    let right = arc(3.4, 0.74) + arc(6.7, 0.7)
    let ko = ease(10, 0.88)
    let jab = arc(2.3, 0.6) + arc(5.35, 0.6)
    let duck = arc(3.72, 0.5) + arc(7.02, 0.5)
    let win = t > 11 ? abs(sin((t - 11) * 4)) : 0
    let x = 329 + 73 * left - 52 * duck
    let y = 427 - 13 * abs(sin(t * 5)) - 66 * win
    let bx = 671 - 64 * right + 42 * jab + 144 * ko
    let by = 424 - 14 * abs(sin(t * 5)) + 48 * ko - 147 * arc(10, 0.97)
    actor(2, 500, 329 - 43 * arc(11, 1), 117, 0, .shades)
    actor(0, x, y, 208, -20 * duck + 8 * left, face: duck > 0.3 ? .squint : nil)
    actor(
      4, bx, by, 201, 22 * jab + 450 * ko, face: ko > 0.1 ? .knockedOut : jab > 0.2 ? .squint : nil)
    prop(.blue, bx - 72 - 110 * right, by + 25 + 21 * ko, 108, -9 + 84 * ko)
    prop(.red, x + 77 + 118 * left, y + 24 - 98 * win, 109, -12 - 58 * win)
    for hit in [2.36, 5.42, 10.0] { fluff(598, 431, hit, .yellow) }
    prop(.belt, x, y + 52, 173 * ease(11, 0.6))
  }

  func alien() {
    let lift = ease(4, 2.5) - ease(7.2, 0.5)
    let crash = ease(8, 1.1) - ease(11, 3.5)
    let x = 500 + 61 * sin(2 * t) * crash + 115 * (1 - ease(0, 3)) + 660 * ease(13, 2.8)
    let y = 292 + 9 * sin(2 * t) + 109 * crash
    let beam = pulse(2.1, 8.1)
    if beam > 0 {
      var p = Path()
      p.move(to: CGPoint(x: x - 30, y: y + 27))
      p.addLine(to: CGPoint(x: 373, y: 521))
      p.addLine(to: CGPoint(x: 627, y: 521))
      p.addLine(to: CGPoint(x: x + 30, y: y + 27))
      p.closeSubpath()
      c.fill(p, with: .color(.mint.opacity(0.18 * beam)))
      for i in 0..<12 {
        let u = (t + Double(i) / 12).truncatingRemainder(dividingBy: 1)
        thread(
          500 + sin(Double(i) * 43) * 66, 497 - 174 * u, 500 + sin(Double(i) * 43) * 66,
          490 - 174 * u, .mint.opacity(beam), 3)
      }
    }
    actor(0, 188 - 57 * crash, 438 - 44 * arc(9, 1), 157, -9)
    actor(3, 798 + 52 * crash, 453, 190, 9)
    actor(
      1, 500, 429 - 65 * lift + 16 * crash, 208, 13 * lift * sin(t * 8),
      face: lift > 0.2 ? .squint : nil)
    actor(4, 517, 304 + 134 * (1 - ease(3.3, 1.4)) - 42 * lift, 92 * beam, 18)
    prop(.ufo, x, y, 210, crash * 20 * sin(5 * t))
    fluff(500, 414, 8.75)
  }

  func bugs() {
    let p = ease(0, 3) - ease(3, 2.4) + ease(5.4, 2.3)
    let x = 235 + 435 * p
    let splat = 8.3
    let flee = ease(10, 4)
    let hunter = x - 123 - 810 * flee
    actor(
      2, hunter, 431 - 20 * abs(sin(t * 6)), 158, 12 * sin(t * 5), .explorer,
      face: flee > 0.1 ? .squint : nil)
    let swing = arc(2.7, 0.62) + arc(5.1, 0.62) + arc(7.9, 0.8)
    prop(.net, hunter + 106, 363 + 90 * swing, 169, -19 + 71 * swing)
    if t < splat {
      prop(
        .bug, x + 25, 467 - 109 * (arc(2.7, 0.84) + arc(5.1, 0.84)) - 8 * abs(sin(t * 12)), 79,
        17 * sin(t * 6))
    } else {
      fluff(x, 465, splat, .red)
      for i in 0..<13 {
        let n = Double(i)
        let u = ease(splat, 1 + n * 0.04)
        let spread = (n - 6) * 48
        let y =
          470 - u * (Double(i % 3) * 51 + 12 * abs(sin(t * 8 + n))) - 111
          * arc(splat, 0.75 + 0.05 * n)
        prop(
          .bug, x + u * spread - 899 * ease(10 + n * 0.09, 4), y, 65 * u, -23 + 17 * sin(t * 7 + n))
      }
    }
  }

  func portals() {
    prop(.cyan, 161, 393, 240, 4 * sin(t * 3))
    prop(.orange, 839, 393, 240, -4 * sin(t * 3))
    for i in 0..<5 {
      let local = (t + Double(i) * 3.2).truncatingRemainder(dividingBy: 16)
      let u = local / 4.15
      if u < 1 {
        let scale = min(1, u * 6, (1 - u) * 6)
        let n = Double(i)
        let x = 161 + 678 * u
        let y = 393 - (i % 2 == 0 ? 109 : -84) * 4 * u * (1 - u)
        actor(
          i, x, y, (125 + n * 4) * scale, 360 * u + (i == 2 ? 360 * u : 0), i == 1 ? .helmet : nil)
      }
    }
    // The last pass sends the net back without its owner.
    if t > 12 {
      let u = progress(12, 3.7)
      prop(.net, 839 - 678 * u, 393 - 77 * arc(12, 3.7), 131 * min(1, u * 6, (1 - u) * 6), -720 * u)
    }
  }

  func swarm() {
    for row in 0..<3 {
      let count = [1, 5, 25][row]
      let gap = 905 / Double(count)
      for i in 0..<count {
        let n = Double(i)
        let parent = row == 2 ? 500 + (Double(i / 5) - 2) * 181 : 500
        let x = 500 + (n - Double(count - 1) / 2) * gap
        let start = row == 1 ? 1.1 + n * 0.38 : 5.0 + n * 0.17
        let u =
          row == 0 ? 1 : ease(start, 0.67) * (1 - ease(13 - Double(row) * 0.8 + n * 0.025, 1.0))
        guard u > 0 else { continue }
        let px = parent + (x - parent) * u
        let y = 274 + Double(row) * 109 - (1 - u) * 84 - abs(sin(t * 5 + n)) * 9
        let d = [124.0, 92, 39][row] * u
        if row > 0 { thread(parent, y - 63 * u, px, y - 0.3 * d, .white.opacity(0.23), 2) }
        actor((i + row + 2) % 5, px, y, d, 4 * sin(t * 8 + n), row == 0 ? .helmet : nil)
        prop(.laptop, px, y + 0.28 * d, d * 0.75)
      }
    }
    fluff(500, 286, 13)
  }

  func pizza(_ alternate: Bool) {
    let lunge = ease(3, 2.2) - ease(6, 0.65)
    let recoil = arc(6, 1.1)
    let leave = ease(10, 4.5)
    for i in 0..<4 {
      let dir = i < 2 ? -1.0 : 1.0
      let inner = i == 1 || i == 2
      let side = (inner ? 226.0 : 399.0) - lunge * (inner ? 130 : 154) + recoil * 50
      let run = abs(sin(t * 9)) * (lunge + leave)
      actor(
        [0, 1, 3, 4][i], 500 + side * dir + leave * (alternate ? -1020 : 1020),
        437 - 34 * run - 75 * recoil, inner ? 171 : 151, -dir * 18 * lunge + recoil * dir * 70,
        face: recoil > 0.1 ? .squint : nil)
    }
    let pop = ease(6.2, 0.67)
    let x = 500 + (alternate ? -748 : 748) * ease(9, 4.4)
    let y = 709 - 286 * pop - 39 * abs(sin(t * 7)) * leave
    actor(2, x, y, 151, leave * 14, .chef)
    prop(
      .slice, x + 78 * pop, 461 - 181 * arc(6, 1.5) + 6 * pop + (y - 423) * ease(7.5, 0.5),
      134 - 26 * pop, progress(6, 1.5) * 360)
    fluff(500, 457, 6, .orange)
  }
}
