import Cocoa
import Security
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}

// Validate the copy on disk against the running app before starting either helper.
// A development build has no bundled backend.
enum BundledBackend {
  static func start() {
    guard let resources = Bundle.main.resourceURL else { return }
    let program = resources.appendingPathComponent("deskd/bin/deskd")
    guard FileManager.default.isExecutableFile(atPath: program.path) else { return }
    DispatchQueue.global(qos: .utility).async {
      if let message = install(program) {
        DispatchQueue.main.async {
          let alert = NSAlert()
          alert.messageText = "Desk couldn’t update its local service"
          alert.informativeText = message
          if let window = NSApp.windows.first { alert.beginSheetModal(for: window) }
        }
      }
    }
  }

  private static func install(_ program: URL) -> String? {
    var running: SecCode?
    var source: SecStaticCode?
    var requirement: SecRequirement?
    var bundle: SecStaticCode?
    let flags = SecCSFlags()
    guard SecCodeCopySelf(flags, &running) == errSecSuccess, let running,
          SecCodeCopyStaticCode(running, flags, &source) == errSecSuccess, let source,
          SecCodeCopyDesignatedRequirement(source, flags, &requirement) == errSecSuccess,
          let requirement,
          SecStaticCodeCreateWithPath(Bundle.main.bundleURL as CFURL, flags, &bundle) == errSecSuccess,
          let bundle,
          SecStaticCodeCheckValidity(bundle, SecCSFlags(rawValue: kSecCSStrictValidate), requirement) == errSecSuccess
    else { return "The app’s signature could not be verified. The installed service was left alone." }

    let task = Process()
    task.executableURL = program
    task.arguments = ["install"]
    task.environment = ["HOME": NSHomeDirectory(), "PATH": "/usr/bin:/bin:/usr/sbin:/sbin"]
    let report = Pipe()
    task.standardOutput = report
    task.standardError = report
    do { try task.run() } catch { return error.localizedDescription }
    let bytes = report.fileHandleForReading.readDataToEndOfFile()
    task.waitUntilExit()
    if task.terminationStatus == 0 { return nil }
    let message = String(decoding: bytes, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    return message.isEmpty ? "The installer stopped before it could verify the update." : message
  }
}
