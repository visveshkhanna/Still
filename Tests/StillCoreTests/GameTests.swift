import StillCore
import XCTest

final class GameTests: XCTestCase {
  func testRoute() {
    var game = Game()
    XCTAssertEqual(game.order.sorted(), Array(0..<6))
    XCTAssertFalse(game.visit(game.order[0]))
    XCTAssertFalse(game.visit(game.order[2]))
    XCTAssertEqual(game.progress, 0)
    for (i, cell) in game.order.enumerated() {
      XCTAssertEqual(game.visit(cell), i == 5)
    }
  }
}
