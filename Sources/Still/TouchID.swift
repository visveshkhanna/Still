import LocalAuthentication
import SwiftUI

@MainActor protocol FingerprintRequest: AnyObject {
  func evaluate(_ reply: @escaping @MainActor (Bool, Error?) -> Void)
  func cancel()
}

@MainActor final class SystemFingerprint: FingerprintRequest {
  private let context = LAContext()

  static var available: Bool {
    let probe = LAContext()
    return probe.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
      && probe.biometryType == .touchID
  }

  func evaluate(_ reply: @escaping @MainActor (Bool, Error?) -> Void) {
    var error: NSError?
    let policy = LAPolicy.deviceOwnerAuthenticationWithBiometrics
    guard context.canEvaluatePolicy(policy, error: &error), context.biometryType == .touchID else {
      reply(false, error)
      return
    }
    context.localizedFallbackTitle = ""
    context.evaluatePolicy(policy, localizedReason: "Unlock Still and return to your desktop.") {
      success, error in
      Task { @MainActor in reply(success, error) }
    }
  }

  func cancel() { context.invalidate() }
}

/// All displays share a single prompt. Discard replies from a previous cover or session.
@MainActor final class TouchIDUnlock: ObservableObject {
  @Published private(set) var pending = false
  @Published private(set) var message: String?
  private var request: FingerprintRequest?
  var setPromptVisible: (Bool) -> Void = { _ in }

  func start(
    using candidate: FingerprintRequest, finish: @escaping () -> Void
  ) {
    guard request == nil else { return }
    request = candidate
    message = nil
    pending = true
    setPromptVisible(true)
    candidate.evaluate { [weak self, weak candidate] success, error in
      guard let self, let candidate, self.request === candidate else { return }
      self.clear()
      if success {
        finish()
      } else if (error as? LAError)?.code != .userCancel {
        self.message = "Touch ID couldn’t unlock Still. Try again or use the option below."
      }
    }
  }

  func cancel() {
    let previous = request
    clear()
    previous?.cancel()
  }

  private func clear() {
    request = nil
    message = nil
    if pending { setPromptVisible(false) }
    pending = false
  }
}
