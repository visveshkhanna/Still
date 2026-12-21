import StillCore
import SwiftUI
import XCTest

@testable import Still

final class WebsiteVideoTests: XCTestCase {
  @MainActor func testExport() throws {
    let env = ProcessInfo.processInfo.environment
    guard let folder = env["STILL_VIDEO_DIR"], let ffmpeg = env["STILL_FFMPEG"] else {
      throw XCTSkip("Run scripts/videos.sh to regenerate website clips.")
    }
    let tile = NSBitmapImageRep(cgImage: GrainGlass.tile)
    let grain = try XCTUnwrap(tile.representation(using: .png, properties: [:]))
    try grain.write(to: URL(fileURLWithPath: folder).appendingPathComponent("grain.png"))
    let fps = 24
    let scenes: [(Theme, String)] = [
      (.reel, "reel"), (.drive, "drive"), (.outage, "outage"), (.alien, "alien"), (.chase, "chase"),
    ]
    for (theme, name) in scenes {
      let file = URL(fileURLWithPath: folder).appendingPathComponent(name + ".mp4")
      let encoder = Process()
      let frames = Pipe()
      encoder.executableURL = URL(fileURLWithPath: ffmpeg)
      encoder.arguments = [
        "-loglevel", "error", "-y", "-f", "image2pipe", "-framerate", String(fps), "-vcodec",
        "mjpeg", "-i", "pipe:0", "-an", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "25",
        "-movflags", "+faststart", file.path,
      ]
      encoder.standardInput = frames
      try encoder.run()
      defer { if encoder.isRunning { encoder.terminate() } }
      // The gallery reel starts with the cast, then cuts to the action in each story.
      let duration =
        theme == .reel ? Stories.intro + Double(Theme.stories.count) * 2 : Stories.length
      for frame in 0..<Int(duration) * fps {
        try autoreleasepool {
          let time = Double(frame) / Double(fps)
          let sceneTime: Double
          if theme == .reel && time >= Stories.intro {
            let offset = time - Stories.intro
            let index = Int(offset / 2)
            let highlights = [4.0, 6.5, 6.0, 9.0, 4.0, 7.5, 3.0, 8.0, 5.8, 5.0]
            sceneTime =
              Stories.intro + Double(index) * Stories.length + highlights[index]
              + offset.truncatingRemainder(dividingBy: 2)
          } else {
            sceneTime = time
          }
          let scene = SceneView(theme: theme, sample: sceneTime)
            .frame(width: 1280, height: 720).environment(\.colorScheme, .dark)
          let image = try XCTUnwrap(ImageRenderer(content: scene).cgImage)
          let jpeg = try XCTUnwrap(
            NSBitmapImageRep(cgImage: image).representation(
              using: .jpeg, properties: [.compressionFactor: 0.95]))
          try frames.fileHandleForWriting.write(contentsOf: jpeg)
        }
      }
      try frames.fileHandleForWriting.close()
      encoder.waitUntilExit()
      XCTAssertEqual(encoder.terminationStatus, 0)
    }
  }
}
