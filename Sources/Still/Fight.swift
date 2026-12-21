import StillCore
import SwiftUI

struct Shot {
  enum Kind { case hit, duck, dodge, knockout, clash }
  let time: Double
  let from: Int
  let to: Int
  let kind: Kind
  var mega = false
  var flight: Double { mega ? 0.42 : 0.3 }
  var impact: Double { kind == .clash ? time + flight / 2 : time + flight }
}

struct Fighter {
  var slot: Double
  var height: Double
  var tilt = 0.0
  var squash = 0.0
  var knocked = false
  var down = 0.0
  var squint = false
  var flash = 0.0
  var recoil = 0.0
  var dropped = false
  var away = 1.0
}

func bump(_ x: Double, _ width: Double) -> Double {
  x > 0 && x < width ? sin(.pi * x / width) : 0
}

func arc(_ x: Double, _ width: Double) -> Double {
  guard x > 0, x < width else { return 0 }
  let u = x / width
  return 4 * u * (1 - u)
}

func smooth(_ x: Double) -> Double { (1 - cos(.pi * min(1, max(0, x)))) / 2 }

// A looping, deterministic shootout. Every effect is a function of loop time.
struct Fight {
  let period: Double
  let homes: [Double]
  let facing: [Double]
  let cover: [Bool]
  let shots: [Shot]
  let cushions: [(x: Double, width: Double, height: Double)]
  let armed: (Int, Double) -> Bool
  let lift: (Int, Double) -> Double
  let drift: (Int, Double) -> Double
  var mega: Set<Int> = []
  var twirl: (Int, Double) -> Double = { _, _ in 0 }
  var glare: (Int, Double) -> Bool = { _, _ in false }
  var panic: (Int, Double) -> Bool = { _, _ in false }

  static let knockout = 2.4
  static let scale = 0.78

  static func of(_ theme: Theme) -> Fight? {
    switch theme {
    case .brawl: brawl
    case .showdown: showdown
    default: nil
    }
  }

  func fighter(_ i: Int, at t: Double) -> Fighter {
    var f = Fighter(slot: homes[i] + drift(i, t), height: lift(i, t))
    for s in shots {
      if s.from == i {
        let d = t - s.time
        if d >= 0, d < 0.3 { f.recoil = max(f.recoil, 1 - d / 0.3) }
        if cover[i] { f.height += 0.085 * bump(d + 0.45, 0.85) }
      }
      guard s.to == i else { continue }
      let away: Double = homes[i] >= homes[s.from] ? 1 : -1
      let d = t - s.impact
      switch s.kind {
      case .hit:
        guard d >= 0, d < 0.55 else { continue }
        let e = sin(.pi * d / 0.55)
        f.slot += away * 0.08 * e
        f.tilt += away * 18 * e
        f.squash += 0.8 * max(0, 1 - d / 0.18)
        f.squint = d < 0.5
        f.flash = max(f.flash, 1 - d / 0.14)
      case .duck:
        f.height -= 0.075 * bump(d + 0.35, 0.8)
      case .dodge:
        let h = arc(d + 0.22, 0.6)
        f.height += 0.21 * h
        f.tilt -= away * 10 * h
        f.squash += max(0, 1 - abs(d - 0.4) * 7)
      case .knockout:
        guard d >= 0, d < Self.knockout + 0.5 else { continue }
        let spin = [90.0, 100, 90, 180, 90][i] * away
        let slide = abs(homes[i]) > 1.5 ? 0.08 : 0.3
        f.flash = max(f.flash, 1 - d / 0.14)
        f.away = away
        if d < 0.4 {
          let u = d / 0.4
          f.slot += away * slide * (1 - pow(1 - u, 2))
          f.height += 0.13 * 4 * u * (1 - u)
          f.tilt += spin * u
          f.squint = true
          f.dropped = true
        } else if d < Self.knockout {
          f.slot += away * slide
          f.tilt += spin
          f.knocked = true
          f.dropped = true
          f.down = min(1, (d - 0.4) / 0.3)
          f.squash += 0.6 * max(0, 1 - (d - 0.4) / 0.15)
        } else {
          let u = (d - Self.knockout) / 0.5
          let e = smooth(u)
          f.slot += away * slide * (1 - e)
          f.tilt += spin * (1 - e)
          f.height += 0.15 * 4 * u * (1 - u)
          f.squint = u < 0.4
          f.dropped = u < 0.3
        }
      case .clash: break
      }
    }
    return f
  }

  func target(_ i: Int, at t: Double) -> Int? {
    let own = shots.filter { $0.from == i }
    guard let first = own.first else { return nil }
    return (own.first { $0.time >= t - 0.35 } ?? first).to
  }
}

extension Fight {
  static let brawl = Fight(
    period: 14,
    homes: [-2.0, -1.02, 0, 1.02, 2.0],
    facing: [1, 1, 1, -1, -1],
    cover: [false, true, false, true, false],
    shots: [
      Shot(time: 0.5, from: 1, to: 3, kind: .hit),
      Shot(time: 1.2, from: 3, to: 1, kind: .duck),
      Shot(time: 1.9, from: 4, to: 1, kind: .hit),
      Shot(time: 2.5, from: 0, to: 4, kind: .dodge),
      Shot(time: 3.1, from: 0, to: 3, kind: .hit),
      Shot(time: 3.7, from: 4, to: 2, kind: .knockout),
      Shot(time: 4.6, from: 1, to: 4, kind: .hit),
      Shot(time: 5.2, from: 3, to: 0, kind: .hit),
      Shot(time: 5.8, from: 4, to: 1, kind: .knockout),
      Shot(time: 6.7, from: 0, to: 3, kind: .clash),
      Shot(time: 6.7, from: 3, to: 0, kind: .clash),
      Shot(time: 7.6, from: 3, to: 0, kind: .dodge),
      Shot(time: 8.6, from: 2, to: 4, kind: .knockout, mega: true),
      Shot(time: 9.3, from: 2, to: 3, kind: .knockout, mega: true),
      Shot(time: 10.1, from: 0, to: 2, kind: .knockout),
      Shot(time: 10.6, from: 1, to: 0, kind: .knockout),
    ],
    cushions: [(x: -0.9, width: 0.62, height: 0.13), (x: 0.9, width: 0.62, height: 0.13)],
    armed: { i, t in i != 2 || (t >= 7.2 && t < 12.85) },
    lift: { i, t in
      switch i {
      case 1: (0..<3).reduce(0) { $0 + 0.14 * arc(t - 11.4 - Double($1) * 0.55, 0.45) }
      case 2 where t < 3.7 || (t > 6.9 && t < 7.2): 0.05 * abs(sin(t * 7))
      default: 0
      }
    },
    drift: { i, t in
      switch i {
      case 0, 4: 0.05 * sin(t * 6 * .pi / 14 + Double(i) * 2)
      case 2 where t < 4: 0.2 * sin(t * 0.75 * .pi)
      default: 0
      }
    },
    mega: [2],
    panic: { i, t in i == 2 && t < 7.2 }
  )

  static let showdown = Fight(
    period: 9,
    homes: [-1.95, -0.62, 0, 0.62, 1.95],
    facing: [1, 1, 1, -1, -1],
    cover: [false, true, true, true, false],
    shots: [
      Shot(time: 2.4, from: 0, to: 4, kind: .clash),
      Shot(time: 2.4, from: 4, to: 0, kind: .clash),
      Shot(time: 3.5, from: 4, to: 0, kind: .dodge),
      Shot(time: 4.3, from: 0, to: 4, kind: .knockout),
    ],
    cushions: [(x: 0, width: 1.9, height: 0.115)],
    armed: { i, _ in i == 0 || i == 4 },
    lift: { i, t in
      guard (1...3).contains(i) else { return 0 }
      let peek = 0.13 * bump(t - [0, 0.6, 1.7, 1.15, 0][i], 0.9)
      let duck = -0.04 * bump(t - 2.4, 0.9)
      let cheer = (0..<3).reduce(0) {
        $0 + 0.2 * arc(t - 4.85 - Double($1) * 0.5 - Double(i) * 0.08, 0.45)
      }
      return -0.04 + peek + duck + cheer
    },
    drift: { i, t in i == 0 || i == 4 ? 0.03 * sin(t * 2 * .pi / 9 + Double(i)) : 0 },
    twirl: { i, t in i == 0 ? 2 * .pi * smooth((t - 5.0) / 0.8) : 0 },
    glare: { i, t in (i == 0 || i == 4) && t < 2.4 }
  )
}

enum Felt {
  static func noise(_ n: Int) -> Double {
    let v = sin(Double(n) * 12.9898 + 78.233) * 43758.5453
    return v - floor(v)
  }

  // A soft stitched felt piece: drop shadow, body, shading, fibres, seam.
  static func piece(
    _ ctx: GraphicsContext, _ rect: CGRect, radius: CGFloat, color: Color, seed: Int,
    rotation: Double = 0, stitch: Bool = true
  ) {
    let shape = Path(roundedRect: rect, cornerRadius: radius)
    var c = ctx
    if rotation != 0 {
      c.translateBy(x: rect.minX, y: rect.minY)
      c.rotate(by: .radians(rotation))
      c.translateBy(x: -rect.minX, y: -rect.minY)
    }
    let scale = min(rect.width, rect.height)
    var shadow = c
    shadow.addFilter(.shadow(color: .black.opacity(0.55), radius: scale * 0.12, y: scale * 0.08))
    shadow.fill(shape, with: .color(color))
    var fuzz = c
    fuzz.addFilter(.blur(radius: scale * 0.04))
    fuzz.stroke(shape, with: .color(color), lineWidth: scale * 0.08)
    var inner = c
    inner.clip(to: shape)
    inner.fill(
      shape,
      with: .linearGradient(
        Gradient(stops: [
          .init(color: .white.opacity(0.28), location: 0),
          .init(color: .clear, location: 0.42),
          .init(color: .black.opacity(0.34), location: 1),
        ]), startPoint: CGPoint(x: rect.midX, y: rect.minY),
        endPoint: CGPoint(x: rect.midX, y: rect.maxY)))
    for k in 0..<36 {
      let n = seed * 97 + k * 3
      let p = CGPoint(
        x: rect.minX + rect.width * noise(n), y: rect.minY + rect.height * noise(n + 1))
      let a = noise(n + 2) * .pi * 2
      let l = scale * 0.09
      var fibre = Path()
      fibre.move(to: p)
      fibre.addLine(to: CGPoint(x: p.x + cos(a) * l, y: p.y + sin(a) * l))
      inner.stroke(
        fibre, with: .color(k.isMultiple(of: 2) ? .white.opacity(0.16) : .black.opacity(0.16)),
        lineWidth: max(0.5, scale * 0.018))
    }
    guard stitch else { return }
    let inset = scale * 0.17
    c.stroke(
      Path(
        roundedRect: rect.insetBy(dx: inset, dy: inset),
        cornerRadius: max(0, radius - inset)),
      with: .color(.white.opacity(0.42)),
      style: StrokeStyle(
        lineWidth: max(0.6, scale * 0.045), lineCap: .round,
        dash: [scale * 0.09, scale * 0.09]))
  }

  static func ball(
    _ ctx: GraphicsContext, at p: CGPoint, radius r: CGFloat, color: Color, opacity: Double = 1
  ) {
    var c = ctx
    c.opacity = opacity
    let rect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
    var glow = c
    glow.addFilter(.blur(radius: r * 0.35))
    glow.fill(Path(ellipseIn: rect.insetBy(dx: -r * 0.15, dy: -r * 0.15)), with: .color(color))
    c.fill(Path(ellipseIn: rect), with: .color(color))
    c.fill(
      Path(ellipseIn: rect),
      with: .radialGradient(
        Gradient(colors: [.white.opacity(0.45), .clear, .black.opacity(0.35)]),
        center: CGPoint(x: p.x - r * 0.35, y: p.y - r * 0.4), startRadius: 0, endRadius: r * 1.6
      ))
  }
}

enum Blaster {
  static let colors = [
    Color(red: 0.97, green: 0.45, blue: 0.30), Color(red: 0.55, green: 0.80, blue: 0.30),
    Color(red: 0.62, green: 0.45, blue: 0.95),
  ]
  static let barrel = Color(red: 0.93, green: 0.89, blue: 0.80)
  static let pom = Color(red: 1.0, green: 0.82, blue: 0.28)

  static func flip(_ angle: Double) -> CGFloat { cos(angle) < 0 ? -1 : 1 }

  static func tip(grip: CGPoint, angle: Double, size s: CGFloat) -> CGPoint {
    let lx = 0.82 * s
    let ly = -0.18 * s * flip(angle)
    return CGPoint(
      x: grip.x + lx * cos(angle) - ly * sin(angle), y: grip.y + lx * sin(angle) + ly * cos(angle))
  }

  static func draw(
    _ ctx: GraphicsContext, grip: CGPoint, angle: Double, size s: CGFloat, color: Color, seed: Int
  ) {
    var c = ctx
    c.translateBy(x: grip.x, y: grip.y)
    c.rotate(by: .radians(angle))
    c.scaleBy(x: 1, y: flip(angle))
    Felt.piece(
      c, CGRect(x: -0.16 * s, y: -0.1 * s, width: 0.17 * s, height: 0.36 * s), radius: 0.08 * s,
      color: color, seed: seed, rotation: 0.22, stitch: false)
    Felt.piece(
      c, CGRect(x: 0.40 * s, y: -0.27 * s, width: 0.34 * s, height: 0.18 * s), radius: 0.09 * s,
      color: barrel, seed: seed + 1)
    Felt.piece(
      c, CGRect(x: -0.30 * s, y: -0.34 * s, width: 0.78 * s, height: 0.30 * s), radius: 0.14 * s,
      color: color, seed: seed + 2)
    Felt.piece(
      c, CGRect(x: 0.70 * s, y: -0.30 * s, width: 0.12 * s, height: 0.24 * s), radius: 0.06 * s,
      color: color, seed: seed + 3, stitch: false)
    Felt.ball(c, at: CGPoint(x: -0.04 * s, y: -0.38 * s), radius: 0.1 * s, color: pom)
  }
}

enum FightPainter {
  static let sizes: [CGFloat] = [0.35, 0.36, 0.39, 0.37, 0.335]

  struct Layout {
    let size: CGSize
    var unit: CGFloat { min(size.width / 1.7, size.height) }
    var floor: CGFloat { size.height - unit * 0.065 }
    func d(_ i: Int) -> CGFloat { unit * 0.91 * sizes[i] * Fight.scale }
    func x(_ slot: Double) -> CGFloat { size.width / 2 + slot * size.width * 0.2 }
    func center(_ i: Int, _ f: Fighter) -> CGPoint {
      CGPoint(x: x(f.slot), y: floor - d(i) * (i == 3 ? 0.30 : 0.425) - unit * 0.8 * f.height)
    }
  }

  struct Aim {
    let grip: CGPoint
    let angle: Double
    let size: CGFloat
  }

  static func aim(_ fight: Fight, _ i: Int, at t: Double, in l: Layout) -> Aim {
    let f = fight.fighter(i, at: t)
    let p = l.center(i, f)
    let s = l.d(i) * (fight.mega.contains(i) ? 0.95 : 0.7)
    var dir = fight.facing[i]
    var angle = dir > 0 ? 0 : Double.pi
    if let j = fight.target(i, at: t) {
      let q = l.center(j, fight.fighter(j, at: t))
      dir = q.x >= p.x ? 1 : -1
      let raw = atan2(Double(q.y - p.y), Double(abs(q.x - p.x)))
      let pitch = min(0.6, max(-0.6, raw))
      angle = dir > 0 ? pitch : .pi - pitch
    }
    angle -= Double(Blaster.flip(angle)) * 0.35 * f.recoil
    angle += fight.twirl(i, t)
    let back = 0.1 * s * f.recoil
    let grip = CGPoint(
      x: p.x + dir * l.d(i) * 0.4 - back * cos(angle), y: p.y + l.d(i) * 0.24 - back * sin(angle))
    return Aim(grip: grip, angle: angle, size: s)
  }

  static func draw(_ base: GraphicsContext, size: CGSize, fight: Fight, time: Double) {
    let l = Layout(size: size)
    let t = time.truncatingRemainder(dividingBy: fight.period)
    var ctx = base
    var shake = 0.0
    for s in fight.shots where s.kind != .duck && s.kind != .dodge {
      let d = t - s.impact
      guard d > 0, d < 0.6 else { continue }
      let amp = s.mega ? 0.028 : s.kind == .knockout ? 0.014 : s.kind == .clash ? 0.01 : 0.006
      shake += amp * exp(-d * 9) * sin(d * 75 + s.time)
    }
    ctx.translateBy(x: l.unit * shake, y: l.unit * shake * 0.6)

    let fighters = (0..<5).map { fight.fighter($0, at: t) }
    let order = (0..<5).sorted { fighters[$0].height < fighters[$1].height }

    for i in 0..<5 where fighters[i].dropped && fight.armed(i, t) {
      let f = fighters[i]
      let s = l.d(i) * (fight.mega.contains(i) ? 0.95 : 0.7)
      let angle = f.away > 0 ? -0.12 : .pi + 0.12
      Blaster.draw(
        ctx, grip: CGPoint(x: l.x(f.slot) - f.away * l.d(i) * 0.75, y: l.floor - s * 0.1),
        angle: angle, size: s, color: color(fight, i), seed: i * 11)
    }
    var hidden = ctx
    hidden.clip(
      to: Path(
        CGRect(
          x: -size.width, y: -size.height, width: size.width * 3, height: size.height + l.floor)))
    for i in order where fight.cover[i] { fighterView(hidden, fight, i, fighters[i], t, l) }
    for (k, cushion) in fight.cushions.enumerated() {
      let w = cushion.width * size.width * 0.2
      let h = l.unit * cushion.height
      let x0 = l.x(cushion.x) - w / 2
      let khaki = Color(red: 0.50, green: 0.45, blue: 0.40)
      let lower = h * 0.6
      let count = max(2, Int((cushion.width / 0.4).rounded()))
      let part = w / CGFloat(count)
      for n in 0..<count {
        Felt.piece(
          ctx,
          CGRect(x: x0 + CGFloat(n) * part, y: l.floor - lower, width: part * 1.04, height: lower),
          radius: lower * 0.45, color: khaki, seed: 400 + k * 10 + n)
      }
      for n in 0..<(count - 1) {
        Felt.piece(
          ctx,
          CGRect(
            x: x0 + CGFloat(n) * part + part * 0.45, y: l.floor - h, width: part * 1.1,
            height: h * 0.52), radius: h * 0.24,
          color: Color(red: 0.56, green: 0.51, blue: 0.45), seed: 500 + k * 10 + n)
      }
    }
    for i in order where !fight.cover[i] { fighterView(ctx, fight, i, fighters[i], t, l) }

    for s in fight.shots { projectile(ctx, fight, s, t, l) }
    for (i, f) in fighters.enumerated() where f.knocked {
      let head = l.center(i, f)
      for k in 0..<3 {
        let a = t * 4 + Double(k) * 2 * .pi / 3
        let p = CGPoint(
          x: head.x + cos(a) * l.d(i) * 0.3, y: head.y - l.d(i) * 0.5 + sin(a) * l.d(i) * 0.08)
        var c = ctx
        c.opacity = f.down
        c.fill(star(p, l.d(i) * 0.05), with: .color(Blaster.pom))
      }
    }
  }

  static func color(_ fight: Fight, _ i: Int) -> Color {
    fight.mega.contains(i) ? Blaster.colors[2] : Blaster.colors[fight.homes[i] < 0 ? 0 : 1]
  }

  static func fighterView(
    _ ctx: GraphicsContext, _ fight: Fight, _ i: Int, _ f: Fighter, _ t: Double, _ l: Layout
  ) {
    let motion = PlushMotion(time: t + Double(i) * 1.19)
    let d = l.d(i)
    var p = l.center(i, f)
    p.y += d * 0.018 * motion.breath
    let face: PlushPainter.Face
    if f.knocked {
      face = .knockedOut
    } else if f.squint {
      face = .squint
    } else {
      var gaze = fight.facing[i] * 0.8
      if fight.panic(i, t) {
        gaze = sin(t * 5.5)
      } else if let j = fight.target(i, at: t) {
        gaze = fight.homes[j] > fight.homes[i] ? 0.8 : -0.8
      }
      let blink = fight.glare(i, t) ? min(motion.blink, 0.5) : motion.blink
      face = .open(gaze: gaze, blink: blink, wink: 0)
    }
    PlushPainter.draw(
      ctx, index: i, size: d, at: p, tilt: f.tilt + (motion.breath - 0.5) * 4, squash: f.squash,
      face: face, flash: f.flash)
    guard fight.armed(i, t), !f.dropped else { return }
    let a = aim(fight, i, at: t, in: l)
    var c = ctx
    if fight.mega.contains(i) {
      let appear = smooth((t - 7.2) / 0.25)
      c.translateBy(x: a.grip.x, y: a.grip.y)
      c.scaleBy(x: appear, y: appear)
      c.translateBy(x: -a.grip.x, y: -a.grip.y)
    }
    Blaster.draw(
      c, grip: a.grip, angle: a.angle, size: a.size, color: color(fight, i), seed: i * 11)
  }

  static func projectile(
    _ ctx: GraphicsContext, _ fight: Fight, _ s: Shot, _ t: Double, _ l: Layout
  ) {
    let d = t - s.time
    guard d >= 0, d < 2 else { return }
    let shooter = aim(fight, s.from, at: s.time, in: l)
    let start = Blaster.tip(grip: shooter.grip, angle: shooter.angle, size: shooter.size)
    let r = l.d(s.from) * (s.mega ? 0.12 : 0.055)

    if d < 0.35 {
      let e = d / 0.35
      var puff = ctx
      puff.addFilter(.blur(radius: r * 0.3))
      for k in 0..<7 {
        let n = Double(k) + s.time * 7
        let a = shooter.angle + (Felt.noise(Int(n * 13)) - 0.5) * 1.8
        let dist = shooter.size * 0.28 * e * (0.5 + Felt.noise(Int(n * 17)))
        let p = CGPoint(x: start.x + cos(a) * dist, y: start.y + sin(a) * dist)
        let rad = r * (0.7 + 1.4 * e) * (0.6 + Felt.noise(Int(n * 19)) * 0.6)
        puff.fill(
          Path(ellipseIn: CGRect(x: p.x - rad, y: p.y - rad, width: rad * 2, height: rad * 2)),
          with: .color(PlushPainter.felt.opacity(0.85 * (1 - e))))
      }
    }

    var end: CGPoint
    var limit = 1.0
    switch s.kind {
    case .clash:
      let other = aim(fight, s.to, at: s.time, in: l)
      let tip = Blaster.tip(grip: other.grip, angle: other.angle, size: other.size)
      end = tip
      limit = 0.5
    case .dodge, .duck:
      end = l.center(s.to, fight.fighter(s.to, at: s.time))
      limit = 3
    default:
      end = l.center(s.to, fight.fighter(s.to, at: s.impact))
      end.x += (start.x < end.x ? -1 : 1) * l.d(s.to) * 0.2
    }
    let lob = l.unit * 0.03
    func point(_ u: Double) -> CGPoint {
      CGPoint(
        x: start.x + (end.x - start.x) * u,
        y: start.y + (end.y - start.y) * u - lob * 4 * u * (1 - u))
    }
    let u = d / s.flight
    if u < limit {
      for k in stride(from: 4, through: 1, by: -1) {
        let back = u - Double(k) * 0.045
        guard back > 0 else { continue }
        Felt.ball(
          ctx, at: point(back), radius: r * (1 - CGFloat(k) * 0.14), color: Blaster.pom,
          opacity: 0.32 / Double(k))
      }
      Felt.ball(ctx, at: point(u), radius: r, color: s.mega ? PlushPainter.felt : Blaster.pom)
    }

    guard s.kind == .hit || s.kind == .knockout || s.kind == .clash else { return }
    let since = t - (s.time + s.flight * limit)
    guard since >= 0, since < 0.9 else { return }
    let p = point(limit)
    let away: CGFloat = end.x >= start.x ? 1 : -1
    let count = s.mega ? 34 : s.kind == .knockout ? 26 : s.kind == .clash ? 22 : 16
    var bits = ctx
    bits.addFilter(.blur(radius: max(0.4, r * 0.12)))
    for k in 0..<count {
      let n = Int(s.time * 100) * 31 + k * 5
      let spread = s.kind == .clash ? Double.pi * 2 : 2.4
      let a = (s.kind == .clash ? 0 : (away > 0 ? 0 : .pi)) + (Felt.noise(n) - 0.5) * spread
      let speed = l.unit * (0.22 + 0.5 * Felt.noise(n + 1)) * (s.mega ? 1.5 : 1)
      let x = p.x + CGFloat(cos(a) * speed * since)
      let y =
        p.y + CGFloat(sin(a) * speed * since - 0.45 * l.unit * since + 0.9 * l.unit * since * since)
      let size = r * (0.25 + 0.4 * Felt.noise(n + 2)) * (1 - since * 0.5)
      let tone =
        s.kind == .clash
        ? (k.isMultiple(of: 2) ? Blaster.pom : PlushPainter.felt)
        : (k.isMultiple(of: 3) ? PlushPainter.felt : PlushPainter.fur[s.to])
      bits.fill(
        Path(ellipseIn: CGRect(x: x - size, y: y - size, width: size * 2, height: size * 2)),
        with: .color(tone.opacity(1 - since / 0.9)))
    }
  }

  static func star(_ c: CGPoint, _ r: CGFloat) -> Path {
    var path = Path()
    for k in 0..<10 {
      let a = Double(k) * .pi / 5 - .pi / 2
      let rad = k.isMultiple(of: 2) ? r : r * 0.45
      let p = CGPoint(x: c.x + cos(a) * rad, y: c.y + sin(a) * rad)
      k == 0 ? path.move(to: p) : path.addLine(to: p)
    }
    path.closeSubpath()
    return path
  }
}
