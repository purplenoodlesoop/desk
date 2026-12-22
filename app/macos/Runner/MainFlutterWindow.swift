import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private let headless = ProcessInfo.processInfo.environment["DESK_HEADLESS"] == "1"
  private var awake: NSObjectProtocol?
  private var folders: FlutterMethodChannel?
  private var presence: FlutterMethodChannel?

  override func awakeFromNib() {
    if #available(macOS 14.0, *) { NativeCaret.hide() }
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

    // Whether the owner is at the Mac, so an update relaunches desk unseen
    // (lib/update/model/presence.dart).
    let presence = FlutterMethodChannel(
      name: "desk/presence",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    presence.setMethodCallHandler { [weak self] call, result in
      guard call.method == "now", let window = self, !window.headless else {
        result(FlutterMethodNotImplemented)
        return
      }
      let session = CGSessionCopyCurrentDictionary() as? [String: Any]
      let anyInput = CGEventType(rawValue: ~0)!
      result([
        "idle": CGEventSource.secondsSinceLastEventType(
          .combinedSessionState, eventType: anyInput),
        "locked": session?["CGSSessionScreenIsLocked"] as? Bool ?? false,
        "active": NSApp.isActive,
        "fullScreen": window.styleMask.contains(.fullScreen),
      ])
    }
    self.presence = presence

    if !headless, CommandLine.arguments.contains("--full-screen") {
      NotificationCenter.default.addObserver(
        forName: NSApplication.didFinishLaunchingNotification, object: nil, queue: .main
      ) { [weak self] _ in
        DispatchQueue.main.async {
          guard let window = self, !window.styleMask.contains(.fullScreen) else { return }
          window.toggleFullScreen(nil)
        }
      }
    }

    super.awakeFromNib()
  }

  private static let offscreen = NSRect(x: -30000, y: -30000, width: 1680, height: 972)

  override func setFrame(_ frameRect: NSRect, display flag: Bool) {
    super.setFrame(headless ? MainFlutterWindow.offscreen : frameRect, display: flag)
  }

  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    headless ? frameRect : super.constrainFrameRect(frameRect, to: screen)
  }

  /// Esc belongs to desk (interrupt, close search): AppKit would take one the
  /// app left unused as "leave full screen". Flutter has seen the key before
  /// either of these; it arrives as a cancel command from a focused text
  /// field, and as a key press otherwise.
  override func cancelOperation(_ sender: Any?) {}

  override func keyDown(with event: NSEvent) {
    let escape: UInt16 = 53
    let modifiers = event.modifierFlags.intersection([.command, .control, .option, .shift])
    if event.keyCode == escape, modifiers.isEmpty { return }
    super.keyDown(with: event)
  }

  override var canBecomeKey: Bool { headless ? false : super.canBecomeKey }

  override var canBecomeMain: Bool { headless ? false : super.canBecomeMain }
}

/// While a Flutter text field has focus, the engine makes a hidden zero-size
/// NSTextView (FlutterTextInputPlugin) the window's first responder. Since
/// macOS 14 AppKit animates that view's insertion point with an
/// NSTextInsertionIndicator, which keeps running inside the window and
/// disrupts the pacing of Flutter's frame presentation: the whole window
/// stutters for as long as a field has focus (flutter/flutter#194947). Flutter
/// draws its own caret, so every indicator stays hidden: AppKit sets its
/// display mode itself whenever focus changes, so whatever it sets becomes
/// hidden, and a new indicator is hidden as it enters a window.
@available(macOS 14.0, *)
enum NativeCaret {
  static func hide() {
    let indicator: AnyClass = NSTextInsertionIndicator.self

    let setter = #selector(setter: NSTextInsertionIndicator.displayMode)
    guard let setMethod = class_getInstanceMethod(indicator, setter) else { return }
    typealias SetMode = @convention(c) (AnyObject, Selector, Int) -> Void
    let set = unsafeBitCast(method_getImplementation(setMethod), to: SetMode.self)
    let hidden = NSTextInsertionIndicator.DisplayMode.hidden.rawValue
    let forced: @convention(block) (NSTextInsertionIndicator, Int) -> Void = { view, _ in
      set(view, setter, hidden)
    }
    method_setImplementation(setMethod, imp_implementationWithBlock(forced))

    let moved = #selector(NSView.viewDidMoveToWindow)
    guard let movedMethod = class_getInstanceMethod(indicator, moved) else { return }
    typealias Moved = @convention(c) (AnyObject, Selector) -> Void
    let original = unsafeBitCast(method_getImplementation(movedMethod), to: Moved.self)
    let attached: @convention(block) (NSTextInsertionIndicator) -> Void = { view in
      original(view, moved)
      set(view, setter, hidden)
    }
    let replacement = imp_implementationWithBlock(attached)
    if !class_addMethod(indicator, moved, replacement, method_getTypeEncoding(movedMethod)) {
      method_setImplementation(movedMethod, replacement)
    }
  }
}
