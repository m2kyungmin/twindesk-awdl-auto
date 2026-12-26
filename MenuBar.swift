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

  func show(_ title: String, _ text: String) {
    hide?.cancel()
    panel?.orderOut(nil)
    let icon = NSImageView(image: NSImage(systemSymbolName: "antenna.radiowaves.left.and.right", accessibilityDescription: nil) ?? NSImage())
    icon.symbolConfiguration = .init(pointSize: 34, weight: .semibold)
    icon.contentTintColor = .black
    let head = NSTextField(labelWithString: title)
    head.font = .systemFont(ofSize: 22, weight: .bold)
    head.textColor = .black
    let body = NSTextField(wrappingLabelWithString: text)
    body.font = .systemFont(ofSize: 15, weight: .medium)
    body.textColor = NSColor.black.withAlphaComponent(0.8)
    body.preferredMaxLayoutWidth = 420
    let words = NSStackView(views: [head, body])
    words.orientation = .vertical
    words.alignment = .leading
    words.spacing = 6
    let stack = NSStackView(views: [icon, words])
    stack.spacing = 18
    stack.translatesAutoresizingMaskIntoConstraints = false
    let back = NSView()
    back.wantsLayer = true
    back.layer?.backgroundColor = NSColor(srgbRed: 1, green: 0.8, blue: 0.1, alpha: 1).cgColor // the same in light and dark
    back.layer?.cornerRadius = 20
    back.layer?.masksToBounds = true
    back.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: back.topAnchor, constant: 20), stack.bottomAnchor.constraint(equalTo: back.bottomAnchor, constant: -20),
      stack.leadingAnchor.constraint(equalTo: back.leadingAnchor, constant: 24), stack.trailingAnchor.constraint(equalTo: back.trailingAnchor, constant: -26),
    ])
    let size = back.fittingSize
    let mouse = NSEvent.mouseLocation
    guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main else { return }
    let area = screen.visibleFrame
    let p = NSPanel(contentRect: NSRect(x: area.midX - size.width / 2, y: area.maxY - area.height * 0.2 - size.height, width: size.width, height: size.height),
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
    NSAnimationContext.runAnimationGroup { $0.duration = 0.25; p.animator().alphaValue = 1 }
    panel = p
    NSAccessibility.post(element: p, notification: .announcementRequested,
                         userInfo: [.announcement: "\(title). \(text)", .priority: NSAccessibilityPriorityLevel.medium.rawValue])
    let work = DispatchWorkItem { [weak self] in self?.panel?.orderOut(nil); self?.panel = nil }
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
    // Only when AirDrop is what turned it on while this Mac is being driven.
    if new == "on airdrop" && old.hasPrefix("off") {
      banner.show(t("AWDL is on for AirDrop", "AirDrop을 쓰도록 AWDL을 켰습니다"),
                  t("The pointer may stutter until a minute after you close AirDrop. Devices can take a few seconds to appear.",
                    "AirDrop을 닫고 1분이 지날 때까지 커서가 조금 끊길 수 있습니다. 기기가 보이기까지 몇 초 걸릴 수 있습니다."))
    }
  }

  private var line: String {
    switch state {
    case "": return t("The helper isn't running", "도우미가 실행 중이 아닙니다")
    case "off driven": return t("AWDL is off: this Mac is being driven", "AWDL 꺼짐: 다른 컴퓨터가 조작 중")
    case "on airdrop": return t("AWDL is on: AirDrop is in use", "AWDL 켜짐: AirDrop 사용 중")
    case "on asked": return t("AWDL is on: you asked for it", "AWDL 켜짐: 직접 켬")
    case "on transfer": return t("AWDL is on: a transfer is running", "AWDL 켜짐: 전송 중")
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
