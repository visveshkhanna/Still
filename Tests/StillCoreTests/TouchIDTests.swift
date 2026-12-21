import LocalAuthentication
import XCTest

@testable import Still

@MainActor private final class Probe: FingerprintRequest {
  var reply: (@MainActor (Bool, Error?) -> Void)?
  var canceled = false
  func evaluate(_ reply: @escaping @MainActor (Bool, Error?) -> Void) { self.reply = reply }
  func cancel() { canceled = true }
}

final class TouchIDTests: XCTestCase {
  @MainActor func testOnePromptAcrossDisplays() async {
    let unlock = TouchIDUnlock()
    let first = Probe()
    let second = Probe()
    var finishes = 0
    var levels = [Bool]()
    unlock.setPromptVisible = { levels.append($0) }
    XCTAssertFalse(unlock.pending)
    XCTAssertTrue(levels.isEmpty)
    unlock.start(using: first) { finishes += 1 }
    unlock.start(using: second) { XCTFail("Unexpected second prompt") }
    XCTAssertTrue(unlock.pending)
    XCTAssertNil(second.reply)
    first.reply?(true, nil)
    first.reply?(true, nil)
    XCTAssertEqual(finishes, 1)
    XCTAssertEqual(levels, [true, false])
    XCTAssertFalse(unlock.pending)
  }

  @MainActor func testFailureAndRetry() async {
    let unlock = TouchIDUnlock()
    let first = Probe()
    let retry = Probe()
    unlock.start(using: first) { XCTFail("Failure must leave the cover up") }
    first.reply?(false, LAError(.biometryLockout))
    XCTAssertFalse(unlock.pending)
    XCTAssertNotNil(unlock.message)
    unlock.start(using: retry) { XCTFail("User canceled") }
    retry.reply?(false, LAError(.userCancel))
    XCTAssertNil(unlock.message)
    XCTAssertFalse(unlock.pending)
  }

  @MainActor func testLateReplyCannotUnlockNewSession() async {
    let unlock = TouchIDUnlock()
    let old = Probe()
    let current = Probe()
    unlock.start(using: old) { XCTFail("Stale prompt unlocked") }
    unlock.cancel()
    XCTAssertTrue(old.canceled)
    unlock.start(using: current) { XCTFail("No fingerprint supplied") }
    old.reply?(true, nil)
    XCTAssertTrue(unlock.pending)
    unlock.cancel()
    XCTAssertFalse(unlock.pending)
  }
}
