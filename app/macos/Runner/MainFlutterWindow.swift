import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private let headless = ProcessInfo.processInfo.environment["DESK_HEADLESS"] == "1"
  private var awake: NSObjectProtocol?
  private var folders: FlutterMethodChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    flutterViewController.backgroundColor = .black
    self.contentViewController = flutterViewController
    self.titlebarAppearsTransparent = true
    self.titleVisibility = .hidden
    self.styleMask.insert(.fullSizeContentView)
    self.backgroundColor = .black

    if headless {
      // Development only: rendered for snapshots, never seen, never focused.
      NSApp.setActivationPolicy(.prohibited)
      self.isExcludedFromWindowsMenu = true
      self.isRestorable = false
      self.setFrame(MainFlutterWindow.offscreen, display: false)
      awake = ProcessInfo.processInfo.beginActivity(
        options: [.userInitiated, .latencyCritical],
        reason: "desk headless development"
      )
    } else {
      self.minSize = NSSize(width: 900, height: 560)
      self.setContentSize(NSSize(width: 1560, height: 920))
      self.center()
      self.setFrameAutosaveName("desk")
    }

    RegisterGeneratedPlugins(registry: flutterViewController)

    let folders = FlutterMethodChannel(
      name: "desk/folder",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    folders.setMethodCallHandler { [weak self] call, result in
      guard call.method == "pick", let window = self else {
        result(FlutterMethodNotImplemented)
        return
      }
      let panel = NSOpenPanel()
      panel.canChooseDirectories = true
      panel.canChooseFiles = false
      panel.canCreateDirectories = true
      panel.allowsMultipleSelection = false
      panel.prompt = "Add"
      window.makeKeyAndOrderFront(nil)
      panel.beginSheetModal(for: window) { response in
        result(response == .OK ? panel.url?.path : nil)
      }
    }
    self.folders = folders

    super.awakeFromNib()
  }

  private static let offscreen = NSRect(x: -30000, y: -30000, width: 1680, height: 972)

  override func setFrame(_ frameRect: NSRect, display flag: Bool) {
    super.setFrame(headless ? MainFlutterWindow.offscreen : frameRect, display: flag)
  }

  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    headless ? frameRect : super.constrainFrameRect(frameRect, to: screen)
  }

  override var canBecomeKey: Bool { headless ? false : super.canBecomeKey }

  override var canBecomeMain: Bool { headless ? false : super.canBecomeMain }
}
