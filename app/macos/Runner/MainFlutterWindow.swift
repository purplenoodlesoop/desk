import Cocoa
import CoreAudio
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

    // What the owner is doing, so that an update cuts nothing short
    // (lib/update/model/presence.dart).
    let presence = FlutterMethodChannel(
      name: "desk/presence",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    presence.setMethodCallHandler { [weak self] call, result in
      guard let window = self, !window.headless else {
        result(FlutterMethodNotImplemented)
        return
      }
      let fullScreen = window.styleMask.contains(.fullScreen)
      switch call.method {
      case "now":
        result([
          "active": NSApp.isActive,
          "fullScreen": fullScreen,
          "dragging": NSEvent.pressedMouseButtons != 0,
          "listening": Microphone.inUse,
          "sinceKey": CGEventSource.secondsSinceLastEventType(
            .combinedSessionState, eventType: .keyDown),
        ])
      case "keep":
        UserDefaults.standard.set(fullScreen, forKey: MainFlutterWindow.opensFullScreen)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.presence = presence
    if !headless {
      FlutterEventChannel(
        name: "desk/presence/changes",
        binaryMessenger: flutterViewController.engine.binaryMessenger
      ).setStreamHandler(PresenceChanges())
    }

    if !headless, UserDefaults.standard.bool(forKey: MainFlutterWindow.opensFullScreen) {
      UserDefaults.standard.removeObject(forKey: MainFlutterWindow.opensFullScreen)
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
    if !headless { BundledBackend.start() }
  }

  /// Said by a desk that an update replaces, for the one that opens next.
  private static let opensFullScreen = "opensFullScreen"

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

/// Says when a button of the mouse was let go, in any app, and when a
/// microphone is turned on or off. Neither needs a permission.
final class PresenceChanges: NSObject, FlutterStreamHandler {
  private var sink: FlutterEventSink?
  private var monitors: [Any] = []
  private var microphone: Microphone.Watch?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    sink = events
    // After the event, so that the button counts as let go.
    let changed = { [weak self] in DispatchQueue.main.async { self?.sink?(nil) } }
    let letGo: NSEvent.EventTypeMask = [.leftMouseUp, .rightMouseUp, .otherMouseUp]
    let elsewhere = NSEvent.addGlobalMonitorForEvents(matching: letGo) { _ in changed() }
    let here = NSEvent.addLocalMonitorForEvents(matching: letGo) { event in
      changed()
      return event
    }
    monitors = [elsewhere, here].compactMap { $0 }
    microphone = Microphone.Watch(changed)
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    monitors.forEach(NSEvent.removeMonitor)
    monitors = []
    microphone = nil
    sink = nil
    return nil
  }
}

/// Whether any app listens to a microphone, as dictation and calls do. Asking
/// for that needs no permission and hears nothing.
enum Microphone {
  /// Tells of each change for as long as it is kept.
  final class Watch {
    private let device: AudioObjectID?
    private let block: AudioObjectPropertyListenerBlock

    init(_ changed: @escaping () -> Void) {
      device = Microphone.device
      block = { _, _ in changed() }
      var somewhere = Microphone.address(kAudioDevicePropertyDeviceIsRunningSomewhere)
      if let device { AudioObjectAddPropertyListenerBlock(device, &somewhere, .main, block) }
    }

    deinit {
      var somewhere = Microphone.address(kAudioDevicePropertyDeviceIsRunningSomewhere)
      if let device { AudioObjectRemovePropertyListenerBlock(device, &somewhere, .main, block) }
    }
  }

  private static var device: AudioObjectID? {
    var device = AudioObjectID(kAudioObjectUnknown)
    var size = UInt32(MemoryLayout<AudioObjectID>.size)
    var input = address(kAudioHardwarePropertyDefaultInputDevice)
    guard
      AudioObjectGetPropertyData(
        AudioObjectID(kAudioObjectSystemObject), &input, 0, nil, &size, &device) == noErr,
      device != kAudioObjectUnknown
    else { return nil }
    return device
  }

  static var inUse: Bool {
    guard let device else { return false }
    var running: UInt32 = 0
    var size = UInt32(MemoryLayout<UInt32>.size)
    var somewhere = address(kAudioDevicePropertyDeviceIsRunningSomewhere)
    return AudioObjectGetPropertyData(device, &somewhere, 0, nil, &size, &running) == noErr
      && running != 0
  }

  private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
    AudioObjectPropertyAddress(
      mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
      mElement: kAudioObjectPropertyElementMain)
  }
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
