// PasteImage — ⌘V в Finder вставляет картинку из буфера обмена файлом в открытую папку.
// Одно приложение: перехват ⌘V, окно настроек, значок в строке меню, автозапуск.
import AppKit
import ApplicationServices
import Combine
import SwiftUI

let bundleID = "io.github.imbabyboy.pasteimage"
/// --preview: только окно в состоянии «Работает», без перехвата и без изменений в системе (для скриншота в README).
let isPreview = CommandLine.arguments.contains("--preview")
let showWindowNote = Notification.Name("io.github.imbabyboy.pasteimage.show")

// MARK: - Сохранение картинки

enum Saver {
    static let imageTypes: [NSPasteboard.PasteboardType] = [
        .png, .tiff, .init("public.jpeg"), .init("com.compuserve.gif"), .init("public.heic"),
    ]

    /// Картинка есть, а файлов нет: если скопированы файлы, Finder вставит их сам.
    static func clipboardHasImageOnly() -> Bool {
        let types = NSPasteboard.general.types ?? []
        if types.contains(.fileURL) { return false }
        return types.contains(where: imageTypes.contains)
    }

    static func imageData() -> (Data, String)? {
        let pb = NSPasteboard.general
        if let d = pb.data(forType: .png) { return (d, "png") }
        if let d = pb.data(forType: .init("public.jpeg")) { return (d, "jpg") }
        if let d = pb.data(forType: .init("com.compuserve.gif")) { return (d, "gif") }
        if let d = pb.data(forType: .init("public.heic")) { return (d, "heic") }
        var tiff = pb.data(forType: .tiff)
        if tiff == nil, let img = NSImage(pasteboard: pb) { tiff = img.tiffRepresentation }
        if let t = tiff, let rep = NSBitmapImageRep(data: t),
           let png = rep.representation(using: .png, properties: [:]) {
            return (png, "png")
        }
        return nil
    }

    static func finderFolder() -> URL {
        let src = "tell application \"Finder\" to get POSIX path of (insertion location as alias)"
        var err: NSDictionary?
        if let path = NSAppleScript(source: src)?.executeAndReturnError(&err).stringValue {
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        return FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
    }

    static func uniqueURL(in dir: URL, ext: String) -> URL {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd 'в' HH.mm.ss"
        let base = "Картинка \(f.string(from: Date()))"
        var url = dir.appendingPathComponent("\(base).\(ext)")
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = dir.appendingPathComponent("\(base) \(n).\(ext)")
            n += 1
        }
        return url
    }

    static func pasteIntoFinder() {
        guard let (data, ext) = imageData() else { NSSound.beep(); return }
        let url = uniqueURL(in: finderFolder(), ext: ext)
        do { try data.write(to: url) } catch { NSSound.beep(); return }
        let esc = url.path.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        var err: NSDictionary?
        NSAppleScript(source: "tell application \"Finder\" to select (POSIX file \"\(esc)\" as alias)")?
            .executeAndReturnError(&err)
    }
}

// MARK: - Перехват ⌘V

var eventTap: CFMachPort?
let kVKey: Int64 = 9  // физическая клавиша V, работает и в русской раскладке

func finderIsEditingText(_ pid: pid_t) -> Bool {
    let app = AXUIElementCreateApplication(pid)
    var focused: CFTypeRef?
    guard AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &focused) == .success,
          let el = focused else { return false }
    var role: CFTypeRef?
    AXUIElementCopyAttributeValue(el as! AXUIElement, kAXRoleAttribute as CFString, &role)
    let r = role as? String ?? ""
    return [kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole, "AXSearchField"].contains(r)
}

let tapCallback: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let t = eventTap, Service.shared.enabled { CGEvent.tapEnable(tap: t, enable: true) }
        return Unmanaged.passUnretained(event)
    }
    guard type == .keyDown,
          event.getIntegerValueField(.keyboardEventKeycode) == kVKey,
          event.flags.intersection([.maskCommand, .maskShift, .maskAlternate, .maskControl]) == .maskCommand,
          let front = NSWorkspace.shared.frontmostApplication,
          front.bundleIdentifier == "com.apple.finder",
          Saver.clipboardHasImageOnly(),
          !finderIsEditingText(front.processIdentifier)
    else { return Unmanaged.passUnretained(event) }

    if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
        DispatchQueue.main.async { Saver.pasteIntoFinder() }
    }
    return nil  // глотаем ⌘V, чтобы Finder не пикал «нечего вставлять»
}

// MARK: - Автозапуск (LaunchAgent)

enum Autostart {
    static let url = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/LaunchAgents/\(bundleID).plist")

    static var isOn: Bool { FileManager.default.fileExists(atPath: url.path) }

    /// Первые сборки назывались local.pasteimage: их автозапуск переносим на новое имя.
    static func migrateLegacy() {
        let legacy = url.deletingLastPathComponent().appendingPathComponent("local.pasteimage.plist")
        guard FileManager.default.fileExists(atPath: legacy.path) else { return }
        try? FileManager.default.removeItem(at: legacy)
        set(true)
    }

    static func set(_ on: Bool) {
        guard on else { try? FileManager.default.removeItem(at: url); return }
        let plist: NSDictionary = [
            "Label": bundleID,
            "ProgramArguments": [Bundle.main.executablePath ?? "", "--autostart"],
            "RunAtLoad": true,
            "ProcessType": "Interactive",
        ]
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        plist.write(to: url, atomically: true)
    }
}

// MARK: - Состояние

enum ServiceState {
    case running, stopped, needsAccess, failed

    var title: String {
        switch self {
        case .running: return "Работает"
        case .stopped: return "Остановлен"
        case .needsAccess: return "Нужен доступ"
        case .failed: return "Не удалось включить перехват"
        }
    }

    var color: Color {
        switch self {
        case .running: return .green
        case .stopped: return .secondary
        case .needsAccess: return .orange
        case .failed: return .red
        }
    }
}

final class Service: ObservableObject {
    static let shared = Service()
    private let defaults = UserDefaults.standard

    @Published private(set) var trusted = AXIsProcessTrusted()
    @Published private(set) var tapReady = false
    @Published var enabled: Bool {
        didSet { defaults.set(enabled, forKey: "enabled"); apply() }
    }
    @Published var showInTray: Bool {
        didSet { defaults.set(showInTray, forKey: "showInTray") }
    }
    @Published var autostart: Bool {
        didSet { Autostart.set(autostart) }
    }

    var state: ServiceState {
        if isPreview { return enabled ? .running : .stopped }
        if !enabled { return .stopped }
        if !trusted { return .needsAccess }
        return tapReady ? .running : .failed
    }

    private init() {
        defaults.register(defaults: ["enabled": true, "showInTray": true])
        if isPreview {  // присваивания в init не вызывают didSet — настройки и автозапуск не трогаются
            enabled = true; showInTray = true; autostart = true
            return
        }
        enabled = defaults.bool(forKey: "enabled")
        showInTray = defaults.bool(forKey: "showInTray")
        autostart = Autostart.isOn
        Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.poll() }
    }

    private func poll() {
        let t = AXIsProcessTrusted()
        if t != trusted { trusted = t }
        apply()
    }

    func apply() {
        if isPreview { return }
        if enabled && trusted && eventTap == nil {
            let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)
            if let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                         options: .defaultTap, eventsOfInterest: mask,
                                         callback: tapCallback, userInfo: nil) {
                eventTap = t
                CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, t, 0), .commonModes)
            }
        }
        if let t = eventTap { CGEvent.tapEnable(tap: t, enable: enabled) }
        let ready = eventTap != nil
        if ready != tapReady { tapReady = ready }
    }

    func requestAccess() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
    }

    func openAccessibilitySettings() {
        let link = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        if let url = URL(string: link) { NSWorkspace.shared.open(url) }
    }
}

// MARK: - Окно

struct SettingsView: View {
    @ObservedObject var s = Service.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable().frame(width: 60, height: 60)
                VStack(alignment: .leading, spacing: 4) {
                    Text("PasteImage").font(.title2.bold())
                    HStack(spacing: 6) {
                        Circle().fill(s.state.color).frame(width: 8, height: 8)
                        Text(s.state.title).foregroundColor(.secondary)
                    }
                }
            }

            Text("Жми **⌘V**, чтобы вставить картинку из буфера обмена в Finder.")
                .fixedSize(horizontal: false, vertical: true)

            if s.state == .needsAccess {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Чтобы ловить ⌘V, включи PasteImage в «Конфиденциальность и безопасность» → «Универсальный доступ».")
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Открыть настройки") { s.openAccessibilitySettings() }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.12))
                .cornerRadius(8)
            }

            Divider()

            Toggle("Показывать в трее", isOn: $s.showInTray).toggleStyle(.checkbox)
            Toggle("Автозапуск при входе в систему", isOn: $s.autostart).toggleStyle(.checkbox)

            Divider()

            HStack {
                Button(s.enabled ? "Остановить сервис" : "Запустить сервис") { s.enabled.toggle() }
                Spacer()
                Button("Выйти") { NSApp.terminate(nil) }
            }
        }
        .padding(20)
        .frame(width: 380)
    }
}

// MARK: - Приложение

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var window: NSWindow?
    var statusItem: NSStatusItem?
    var subs = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ note: Notification) {
        if isPreview {
            setupMainMenu()
            showWindow()
            return
        }
        // Второй экземпляр: просим первый показать окно и выходим.
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0 != NSRunningApplication.current }
        if !others.isEmpty {
            DistributedNotificationCenter.default()
                .postNotificationName(showWindowNote, object: nil, userInfo: nil, deliverImmediately: true)
            NSApp.terminate(nil)
            return
        }
        DistributedNotificationCenter.default()
            .addObserver(forName: showWindowNote, object: nil, queue: .main) { [weak self] _ in
                self?.showWindow()
            }

        setupMainMenu()
        Autostart.migrateLegacy()
        let s = Service.shared
        if s.autostart { Autostart.set(true) }  // обновить путь, если приложение переносили
        s.apply()
        updateStatusItem()
        s.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.updateStatusItem() }
            .store(in: &subs)

        let fromAutostart = CommandLine.arguments.contains("--autostart")
        if !s.trusted { s.requestAccess() }
        if !fromAutostart || !s.trusted { showWindow() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    @objc func showWindow() {
        if window == nil {
            let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable],
                             backing: .buffered, defer: false)
            w.title = "PasteImage"
            w.isReleasedWhenClosed = false
            w.contentView = NSHostingView(rootView: SettingsView())
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    @objc func toggleService() { Service.shared.enabled.toggle() }

    func updateStatusItem() {
        let s = Service.shared
        if s.showInTray {
            if statusItem == nil {
                let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
                let img = NSImage(systemSymbolName: "photo.on.rectangle.angled",
                                  accessibilityDescription: "PasteImage")
                img?.isTemplate = true
                item.button?.image = img
                let menu = NSMenu()
                menu.delegate = self
                item.menu = menu
                statusItem = item
            }
            statusItem?.button?.appearsDisabled = s.state != .running
        } else if let item = statusItem {
            NSStatusBar.system.removeStatusItem(item)
            statusItem = nil
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let s = Service.shared
        menu.removeAllItems()
        let status = NSMenuItem(title: "PasteImage: \(s.state.title.lowercased())", action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(.separator())
        menu.addItem(withTitle: s.enabled ? "Остановить сервис" : "Запустить сервис",
                     action: #selector(toggleService), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Настройки…", action: #selector(showWindow), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Выйти", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
    }

    func setupMainMenu() {
        // Строки меню у фонового приложения не видно, но ⌘W и ⌘Q в окне работают через него.
        let main = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Закрыть окно", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        appMenu.addItem(withTitle: "Выйти", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)
        NSApp.mainMenu = main
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
