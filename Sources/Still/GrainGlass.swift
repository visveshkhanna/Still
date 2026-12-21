import SwiftUI

/// A fixed layer of fine surface grain. Reuse the same tile on all displays so
/// the noise stays still while the characters and video move beneath it.
struct GrainGlass: View {
  static let tile: CGImage = {
    let side = 512
    var pixels = [UInt8](repeating: 0, count: side * side * 4)
    var seed: UInt64 = 0x5167A55
    for i in stride(from: 0, to: pixels.count, by: 4) {
      seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      let sample = Int(seed >> 56) - 128
      let alpha = UInt8(abs(sample) / 5)
      let light: UInt8 = sample > 0 ? alpha : 0
      pixels[i] = light
      pixels[i + 1] = light
      pixels[i + 2] = light
      pixels[i + 3] = alpha
    }
    return CGImage(
      width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32,
      bytesPerRow: side * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
      provider: CGDataProvider(data: Data(pixels) as CFData)!, decode: nil,
      shouldInterpolate: false, intent: .defaultIntent)!
  }()

  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    if !reduceTransparency {
      Rectangle()
        .fill(.ultraThinMaterial)
        .environment(\.colorScheme, .dark)
        .opacity(0.14)
        .overlay {
          Rectangle().fill(
            ImagePaint(image: Image(decorative: Self.tile, scale: 1).interpolation(.none)))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
  }
}
