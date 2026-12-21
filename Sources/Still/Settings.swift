import Carbon
import CommonCrypto
import StillCore
import SwiftUI

enum Phrase {
  static func digest(_ input: String, salt: [UInt8]) -> Data? {
    let bytes = Array(input.precomposedStringWithCanonicalMapping.utf8CString)
    var output = [UInt8](repeating: 0, count: 32)
    let result = CCKeyDerivationPBKDF(
      CCPBKDFAlgorithm(kCCPBKDF2), bytes, bytes.count - 1,
      salt, salt.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 600000, &output, 32)
    return result == kCCSuccess ? Data(salt + output) : nil
  }
  static func matches(_ input: String, stored: Data) -> Bool {
    stored.count == 48 && digest(input, salt: Array(stored.prefix(16))) == stored
  }
}

final class Shortcut {
  private var ref: EventHotKeyRef?
  static let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ").map(String.init)
  static let keys: [UInt32] = [
    0, 11, 8, 2, 14, 3, 5, 4, 34, 38, 40, 37, 46, 45, 31, 35, 12, 15, 1, 17, 32, 9, 13, 7, 16, 6,
  ]
  static let modifiers = ["⌃⌥", "⌘⇧", "⌘⌥", "⌃⌥⌘"]
  init() {
    var spec = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, _ in
        DispatchQueue.main.async { (NSApp.delegate as? AppDelegate)?.start() }
        return noErr
      }, 1, &spec, nil, nil)
  }
  func bind(_ letter: Int, _ modifier: Int) -> Bool {
    if let ref { UnregisterEventHotKey(ref) }
    ref = nil
    let flags = [
      controlKey | optionKey, cmdKey | shiftKey, cmdKey | optionKey,
      controlKey | optionKey | cmdKey,
    ]
    return RegisterEventHotKey(
      Self.keys[letter], UInt32(flags[modifier]),
      EventHotKeyID(signature: 0x5354_494C, id: 1), GetApplicationEventTarget(), 0, &ref) == noErr
  }
}

final class Preferences: ObservableObject {
  @Published var scene = Theme.selection(UserDefaults.standard.string(forKey: "scene")) {
    didSet { UserDefaults.standard.set(scene, forKey: "scene") }
  }
  @Published var letter = UserDefaults.standard.object(forKey: "letter") as? Int ?? 18 {
    didSet { UserDefaults.standard.set(letter, forKey: "letter") }
  }
  @Published var modifier = UserDefaults.standard.object(forKey: "modifier") as? Int ?? 0 {
    didSet { UserDefaults.standard.set(modifier, forKey: "modifier") }
  }
  @Published var phrase = UserDefaults.standard.data(forKey: "phrase") ?? Data() {
    didSet { UserDefaults.standard.set(phrase, forKey: "phrase") }
  }
  @Published var puzzle = UserDefaults.standard.object(forKey: "puzzle") as? Bool ?? true {
    didSet { UserDefaults.standard.set(puzzle, forKey: "puzzle") }
  }
  @Published var touchID = UserDefaults.standard.bool(forKey: "touchID") {
    didSet { UserDefaults.standard.set(touchID, forKey: "touchID") }
  }

  @Published var conflict = false
  let shortcut = Shortcut()
  var label: String { Shortcut.modifiers[modifier] + Shortcut.letters[letter] }
  func bind() { conflict = !shortcut.bind(letter, modifier) }
}

struct Settings: View {
  @ObservedObject var prefs: Preferences
  let start: () -> Void
  @State private var phrase = ""
  @State private var confirm = ""
  @State private var failed = false
  @State private var available = false
  var body: some View {
    VStack(spacing: 16) {
      ThemePreview(selection: prefs.scene).id(prefs.scene)
        .frame(height: 232).clipShape(RoundedRectangle(cornerRadius: 18))
      HStack {
        Text("Still").font(.largeTitle.bold())
        Spacer()
        Button("Start") { start() }.keyboardShortcut(.defaultAction)
          .controlSize(.large).buttonStyle(.borderedProminent)
          .disabled(!phrase.isEmpty || !confirm.isEmpty)
      }
      Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 12) {
        GridRow {
          Text("Theme")
          Picker("Theme", selection: $prefs.scene) {
            Text("Random · Shuffle all").tag("Random")
            ForEach(Theme.allCases, id: \.self) {
              Text($0 == .reel ? "Story Reel · 10 stories" : $0.rawValue).tag($0.rawValue)
            }
          }.labelsHidden()
        }
        GridRow {
          Text("Start shortcut")
          HStack {
            Picker("Modifiers", selection: $prefs.modifier) {
              ForEach(0..<4) { Text(Shortcut.modifiers[$0]).tag($0) }
            }.labelsHidden().onChange(of: prefs.modifier) { _ in prefs.bind() }
            Picker("Key", selection: $prefs.letter) {
              ForEach(0..<26) { Text(Shortcut.letters[$0]).tag($0) }
            }.labelsHidden().onChange(of: prefs.letter) { _ in prefs.bind() }
          }
        }
        if prefs.conflict { Text("Shortcut unavailable. Choose another.").foregroundStyle(.red) }
        GridRow {
          Text("Touch ID")
          VStack(alignment: .leading, spacing: 3) {
            Toggle("Allow fingerprint unlock", isOn: $prefs.touchID)
              .disabled(!available && !prefs.touchID)
            Text(
              available
                ? "Unlock asks for Touch ID first. Cancel to use your usual method."
                : "Touch ID is unavailable. Check System Settings."
            )
            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
          }
        }
        GridRow {
          Text("Unlock")
          Toggle("Select six items in order", isOn: $prefs.puzzle).disabled(prefs.phrase.isEmpty)
        }
        GridRow {
          Text(prefs.phrase.isEmpty ? "Optional phrase" : "Phrase enabled")
          VStack(alignment: .leading) {
            SecureField("Enter a new phrase", text: $phrase)
            SecureField("Confirm phrase", text: $confirm)
            HStack {
              Button("Save phrase") {
                let salt = (0..<16).map { _ in UInt8.random(in: 0...255) }
                guard let value = Phrase.digest(phrase, salt: salt) else {
                  failed = true
                  return
                }
                prefs.phrase = value
                phrase = ""
                confirm = ""
                failed = false
              }.disabled(
                phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || phrase != confirm)
              if !prefs.phrase.isEmpty {
                Button("Remove") {
                  prefs.puzzle = true
                  prefs.phrase = Data()
                  phrase = ""
                  confirm = ""
                }
              }
            }
            if failed { Text("Couldn’t save phrase").foregroundStyle(.red) }
          }
        }
      }
      Divider()
      Text(
        "Still keeps your display awake. Anyone can complete the sequence. For privacy, use the macOS Lock Screen."
      )
      .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }.padding(22).frame(width: 456)
      .onAppear { available = SystemFingerprint.available }
      .onReceive(
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
      ) { _ in
        available = SystemFingerprint.available
      }
  }
}
