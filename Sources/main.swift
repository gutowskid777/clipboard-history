import AppKit
import SwiftUI
import Combine
import ServiceManagement

/// A menu-bar app: no Dock icon, one clipboard icon in the menu bar, the history panel on the hotkey.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()
    private let openItem = NSMenuItem(title: "Open Clipboard History", action: #selector(openHistory), keyEquivalent: "")

    func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.setActivationPolicy(.accessory)
        makeStatusItem()
        ClipboardHistory.shared.start()
        registerHotkey()
        Settings.shared.$hotkey.dropFirst().sink { [weak self] _ in
            DispatchQueue.main.async { self?.registerHotkey() }
        }.store(in: &cancellables)

        if CommandLine.arguments.contains("--show") {
            ClipboardWindowController.shared.show()
        } else if !UserDefaults.standard.bool(forKey: "didFirstLaunch") {
            UserDefaults.standard.set(true, forKey: "didFirstLaunch")
            openSettings()
        }
    }

    /// Opening the app again from Finder or Spotlight while it is running shows Settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openSettings()
        return false
    }

    // MARK: Hotkey

    private(set) var hotkeyTaken = false

    func registerHotkey() {
        HotKeyCenter.shared.unregisterAll()
        hotkeyTaken = false
        let hk = Settings.shared.hotkey
        if let mods = HotKeyCenter.modifiers(for: hk) {
            hotkeyTaken = !HotKeyCenter.shared.register(keyCode: HotKeyCenter.keyV, modifiers: mods) {
                Task { @MainActor in ClipboardWindowController.shared.toggle() }
            }
        }
        openItem.title = hk == .off ? "Open Clipboard History" : "Open Clipboard History   \(hk.label)"
    }

    // MARK: Menu bar

    private func makeStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Clipboard History")
        let menu = NSMenu()
        openItem.target = self
        menu.addItem(openItem)
        menu.addItem(.separator())
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Clipboard History", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
    }

    @objc private func openHistory() { ClipboardWindowController.shared.show() }

    @objc func openSettings() {
        if settingsWindow == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 420),
                             styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = "Clipboard History"
            w.isReleasedWhenClosed = false
            w.contentViewController = NSHostingController(rootView: SettingsView(app: self))
            w.center()
            settingsWindow = w
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    let app: AppDelegate
    @ObservedObject private var settings = Settings.shared
    @State private var ax = AXIsProcessTrusted()
    @State private var atLogin = SMAppService.mainApp.status == .enabled
    @State private var taken = false
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section {
                Toggle("Keep a history of what you copy", isOn: $settings.enabled)
                Picker("Open it with", selection: $settings.hotkey) {
                    ForEach(Settings.Hotkey.allCases) { Text($0.label).tag($0) }
                }
                if taken {
                    Text("Another app already uses this shortcut. Pick a different one, or open the history from the menu bar.")
                        .font(.caption).foregroundStyle(.orange)
                }
                Toggle("⏎ pastes into the app you were in (otherwise it just copies)", isOn: $settings.pasteDirectly)
                Picker("Keep", selection: $settings.limit) {
                    ForEach([100, 300, 1000], id: \.self) { Text("Last \($0) items").tag($0) }
                }
                Toggle("Open at login", isOn: $atLogin)
                    .onChange(of: atLogin) { _, on in
                        do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister() }
                        catch { atLogin = SMAppService.mainApp.status == .enabled }
                    }
            }
            Section("Pasting") {
                if ax {
                    Label("Accessibility is on: ⏎ pastes straight into your app.", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    Text("To paste for you, the app needs Accessibility (System Settings › Privacy & Security › Accessibility). Until then ⏎ copies and you press ⌘V.")
                        .font(.caption).foregroundStyle(.secondary)
                    Button("Allow Accessibility…") {
                        let opts = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
                        _ = AXIsProcessTrustedWithOptions(opts)
                    }
                }
            }
            Section {
                HStack {
                    Button("Clear history") { ClipboardHistory.shared.clearUnpinned() }
                    Text("Pinned items stay. Password manager copies are never saved. Nothing leaves your Mac.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { taken = app.hotkeyTaken }
        .onChange(of: settings.hotkey) { _, _ in DispatchQueue.main.async { taken = app.hotkeyTaken } }
        .onReceive(tick) { _ in ax = AXIsProcessTrusted() }
    }
}

MainActor.assumeIsolated {
    let delegate = AppDelegate()
    NSApplication.shared.delegate = delegate
    NSApplication.shared.run()
}
