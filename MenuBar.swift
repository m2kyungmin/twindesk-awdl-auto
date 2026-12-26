// The menu bar side of awdl-auto: shows whether AWDL is on, says so on screen when AirDrop turned it
// on, and asks for it for five minutes. It has no privileges: it reads the state the root helper
// writes and touches a file in the user's own folder.
import AppKit

let statePath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "/var/run/awdl-auto.state"
let folder = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/awdl-auto")
let keepOn = folder.appendingPathComponent("keep-on")
let korean = Locale.preferredLanguages.first?.hasPrefix("ko") ?? false
func t(_ en: String, _ ko: String) -> String { korean ? ko : en }

final class Banner {
  private var panel: NSPanel?
  private var hide: DispatchWorkItem?

  /// The system's own material: Liquid Glass where there is one, the blurred one before that.
  private static func material(_ content: NSView, _ size: NSSize) -> NSView {
    let frame = NSRect(origin: .zero, size: size)
    content.frame = frame
    #if compiler(>=6.2)
    if #available(macOS 26.0, *) {
      let glass = NSGlassEffectView(frame: frame)
      glass.cornerRadius = 26
      content.wantsLayer = true // over the glass and under the words: readable whatever is behind
      content.layer?.cornerRadius = 26
      content.layer?.cornerCurve = .continuous
      NSApp.effectiveAppearance.performAsCurrentDrawingAppearance {
        content.layer?.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.75).cgColor
      }
      glass.contentView = content
      return glass
    }
    #endif
    let blur = NSVisualEffectView(frame: frame)
    blur.material = .popover
    blur.state = .active
    blur.wantsLayer = true
    blur.layer?.cornerRadius = 18
    blur.layer?.cornerCurve = .continuous
    blur.layer?.masksToBounds = true
    content.autoresizingMask = [.width, .height]
    blur.addSubview(content)
    return blur
  }

  func show(_ title: String, _ text: String) {
    hide?.cancel()
    panel?.orderOut(nil)
    let icon = NSImageView(image: NSImage(systemSymbolName: "antenna.radiowaves.left.and.right", accessibilityDescription: nil) ?? NSImage())
    icon.symbolConfiguration = .init(pointSize: 19, weight: .medium)
    icon.contentTintColor = .white
    icon.translatesAutoresizingMaskIntoConstraints = false
    let disc = NSView()
    disc.wantsLayer = true
    disc.layer?.backgroundColor = NSColor.systemBlue.cgColor
    disc.layer?.cornerRadius = 22
    disc.addSubview(icon)
    let head = NSTextField(labelWithString: title)
    head.font = .systemFont(ofSize: 15, weight: .semibold)
    let body = NSTextField(wrappingLabelWithString: text)
    body.font = .systemFont(ofSize: 13)
    body.preferredMaxLayoutWidth = 330
    let words = NSStackView(views: [head, body])
    words.orientation = .vertical
    words.alignment = .leading
    words.spacing = 3
    let stack = NSStackView(views: [disc, words])
    stack.spacing = 14
    stack.translatesAutoresizingMaskIntoConstraints = false
    let content = NSView()
    content.addSubview(stack)
    NSLayoutConstraint.activate([
      disc.widthAnchor.constraint(equalToConstant: 44), disc.heightAnchor.constraint(equalToConstant: 44),
      icon.centerXAnchor.constraint(equalTo: disc.centerXAnchor), icon.centerYAnchor.constraint(equalTo: disc.centerYAnchor),
      stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 16), stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -16),
      stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 18), stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -24),
    ])
    let size = content.fittingSize
    let back = Self.material(content, size)
    let mouse = NSEvent.mouseLocation
    guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main else { return }
    let area = screen.visibleFrame
    let place = NSRect(x: area.midX - size.width / 2, y: area.maxY - size.height - 12, width: size.width, height: size.height)
    let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    let p = NSPanel(contentRect: still ? place : place.offsetBy(dx: 0, dy: 40),
                    styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    p.isOpaque = false
    p.backgroundColor = .clear
    p.hasShadow = true
    p.level = .statusBar
    p.ignoresMouseEvents = true // never in the way of a click
    p.isReleasedWhenClosed = false
    p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
    p.contentView = back
    p.alphaValue = 0
    p.orderFrontRegardless()
    NSAnimationContext.runAnimationGroup {
      $0.duration = 0.45
      $0.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1.0)
      p.animator().alphaValue = 1
      p.animator().setFrame(place, display: true)
    }
    panel = p
    NSAccessibility.post(element: p, notification: .announcementRequested,
                         userInfo: [.announcement: "\(title). \(text)", .priority: NSAccessibilityPriorityLevel.medium.rawValue])
    let work = DispatchWorkItem { [weak self] in
      NSAnimationContext.runAnimationGroup({ $0.duration = 0.3; p.animator().alphaValue = 0 }, completionHandler: {
        p.orderOut(nil)
        if self?.panel === p { self?.panel = nil }
      })
    }
    hide = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 8, execute: work)
  }
}

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
  private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  private let banner = Banner()
  private var state = ""

  func applicationDidFinishLaunching(_ note: Notification) {
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let menu = NSMenu()
    menu.delegate = self
    item.menu = menu
    refresh()
    let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in self?.refresh() }
    timer.tolerance = 0.2
    RunLoop.main.add(timer, forMode: .common)
  }

  private func refresh() {
    let new = ((try? String(contentsOfFile: statePath, encoding: .utf8)) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    guard new != state || item.button?.image == nil else { return }
    let old = state
    state = new
    let off = new.hasPrefix("off")
    let name = new.isEmpty ? "exclamationmark.triangle" : off ? "wifi.slash" : "antenna.radiowaves.left.and.right"
    item.button?.image = NSImage(systemSymbolName: name, accessibilityDescription: line)
    item.button?.toolTip = line
    // Only when AirDrop is what turned it on while TwinDesk is driving.
    if new == "on airdrop" && old.hasPrefix("off") {
      banner.show(t("AWDL is on for AirDrop", "AirDrop을 위해 AWDL을 켰습니다"),
                  t("The pointer may stutter for now. AWDL goes off again a minute after you close AirDrop.",
                    "그동안 커서가 조금 끊길 수 있습니다.\nAirDrop을 닫고 1분이 지나면 자동으로 꺼집니다."))
    }
  }

  private var line: String {
    switch state {
    case "": return t("The helper isn't running", "도우미가 실행 중이 아닙니다")
    case "off driven": return t("AWDL is off: this Mac is being driven", "AWDL 꺼짐: 다른 컴퓨터가 조작 중")
    case "off driving": return t("AWDL is off: you're driving another computer", "AWDL 꺼짐: 다른 컴퓨터를 조작 중")
    case "on airdrop": return t("AWDL is on: AirDrop is in use", "AWDL 켜짐: AirDrop 사용 중")
    case "on asked": return t("AWDL is on: you asked for it", "AWDL 켜짐: 직접 켬")
    case "on transfer": return t("AWDL is on: a device is using it", "AWDL 켜짐: 다른 기기가 사용 중")
    default: return t("AWDL is on", "AWDL 켜짐")
    }
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    menu.addItem(withTitle: line, action: nil, keyEquivalent: "")
    menu.addItem(.separator())
    let asked = state == "on asked"
    let keep = menu.addItem(withTitle: asked ? t("Back to automatic", "자동으로 되돌리기") : t("Keep AWDL on for 5 minutes", "5분 동안 AWDL 켜 두기"),
                            action: asked ? #selector(automatic) : #selector(keepItOn), keyEquivalent: "")
    keep.target = self
    if state.isEmpty { keep.action = nil }
  }

  @objc private func keepItOn() {
    try? FileManager.default.removeItem(at: keepOn)
    FileManager.default.createFile(atPath: keepOn.path, contents: nil)
  }

  @objc private func automatic() { try? FileManager.default.removeItem(at: keepOn) }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
