import Cocoa
import CoreVideo
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private let headless = ProcessInfo.processInfo.environment["DESK_HEADLESS"] == "1"
  private var awake: NSObjectProtocol?
  private var folders: FlutterMethodChannel?
  private var vsyncProbe: VsyncProbe?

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
    if !headless {
      vsyncProbe = VsyncProbe(window: self, content: flutterViewController.view)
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

  override var canBecomeKey: Bool { headless ? false : super.canBecomeKey }

  override var canBecomeMain: Bool { headless ? false : super.canBecomeMain }
}

/// Diagnostics for the choppy episodes: Flutter's engine starts every frame
/// on a CVDisplayLink tick, so this keeps its own CVDisplayLink on the same
/// display and writes, once a second, how many ticks it delivered and the
/// display's actual refresh period to ~/Library/Logs/desk-vsync.log. It only
/// observes; a CVDisplayLink asks the display for nothing.
final class VsyncProbe {
  private var link: CVDisplayLink?
  private var display: CGDirectDisplayID = 0
  private var ticks = 0
  private var lock = os_unfair_lock()
  private var timer: Timer?
  private let file: URL
  private static let limit = 5_000_000
  private weak var content: NSView?
  private var presents = 0
  private var shown: [ObjectIdentifier] = []

  init(window: NSWindow, content: NSView) {
    self.content = content
    file = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent("Library/Logs/desk-vsync.log")
    attach(to: window.screen)
    NotificationCenter.default.addObserver(
      forName: NSWindow.didChangeScreenNotification, object: window, queue: .main
    ) { [weak self, weak window] _ in
      self?.attach(to: window?.screen)
    }
    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
      self?.write()
    }
  }

  private func attach(to screen: NSScreen?) {
    if let link { CVDisplayLinkStop(link) }
    link = nil
    guard
      let number = screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")]
        as? NSNumber
    else { return }
    display = CGDirectDisplayID(number.uint32Value)
    var created: CVDisplayLink?
    CVDisplayLinkCreateWithCGDisplay(display, &created)
    guard let created else { return }
    CVDisplayLinkSetOutputHandler(created) { [weak self] _, _, _, _, _ in
      guard let self else { return kCVReturnSuccess }
      os_unfair_lock_lock(&self.lock)
      self.ticks += 1
      os_unfair_lock_unlock(&self.lock)
      DispatchQueue.main.async { self.look() }
      return kCVReturnSuccess
    }
    CVDisplayLinkStart(created)
    link = created
  }

  /// What the screen gets is the contents of the Flutter view's layers (the
  /// IOSurfaces the engine presents); a frame reached the window when one of
  /// them changed since the last tick.
  private func look() {
    var now: [ObjectIdentifier] = []
    func collect(_ layer: CALayer?, _ depth: Int) {
      guard let layer, depth < 4 else { return }
      if let contents = layer.contents { now.append(ObjectIdentifier(contents as AnyObject)) }
      for sublayer in layer.sublayers ?? [] { collect(sublayer, depth + 1) }
    }
    collect(content?.layer, 0)
    if now != shown {
      presents += 1
      shown = now
    }
  }

  private func write() {
    os_unfair_lock_lock(&lock)
    let counted = ticks
    ticks = 0
    os_unfair_lock_unlock(&lock)
    let actual = link.map { CVDisplayLinkGetActualOutputVideoRefreshPeriod($0) } ?? 0
    let nominal = link.map { CVDisplayLinkGetNominalOutputVideoRefreshPeriod($0) }
    let nominalMs = nominal.map {
      $0.timeScale == 0 ? 0 : Double($0.timeValue) / Double($0.timeScale) * 1000
    } ?? 0
    let stamp = ISO8601DateFormatter.string(
      from: Date(), timeZone: .current,
      formatOptions: [.withFullDate, .withFullTime, .withFractionalSeconds])
    let presented = presents
    presents = 0
    let line = String(
      format: "%@ ticks=%d presents=%d actual=%.2fms nominal=%.2fms display=%u running=%d\n",
      stamp, counted, presented, actual * 1000, nominalMs, display,
      link.map { CVDisplayLinkIsRunning($0) ? 1 : 0 } ?? 0)
    append(line)
  }

  private func append(_ line: String) {
    let manager = FileManager.default
    if let size = try? manager.attributesOfItem(atPath: file.path)[.size] as? Int,
      size > VsyncProbe.limit
    {
      try? manager.removeItem(at: file.appendingPathExtension("1"))
      try? manager.moveItem(at: file, to: file.appendingPathExtension("1"))
    }
    guard let data = line.data(using: .utf8) else { return }
    if let handle = try? FileHandle(forWritingTo: file) {
      handle.seekToEndOfFile()
      handle.write(data)
      try? handle.close()
    } else {
      try? data.write(to: file)
    }
  }
}
