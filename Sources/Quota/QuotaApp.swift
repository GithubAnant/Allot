import AppKit
import SwiftUI
import CoreText
import Sparkle

@main struct AllotApp {
    @MainActor static func main() {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        let delegate = AppDelegate(); application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }
}
@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = T3Store()
    private var item: NSStatusItem!
    private let popover = NSPopover()
    private let navigation = PopoverNavigation()
    private var updaterController: SPUStandardUpdaterController?
    func applicationDidFinishLaunching(_ notification: Notification) {
        if let font = QuotaResources.bundle.url(forResource: "Geist-Regular", withExtension: "ttf") { CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil) }
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--probe") || arguments.contains("--render") {
            Task {
                await store.refresh()
                for account in store.limitAccounts.values.sorted(by: { $0.key < $1.key }) {
                    print("\(account.displayName ?? account.driver): " + account.limits.windows.map { "\($0.label): \(Int((100 - $0.usedPercent).rounded()))% left" }.joined(separator: "; "))
                }
                if let summary = store.summary { print("Allot last \(store.days) days: \(T3Format.money(summary.costUsd)) API estimate, \(T3Format.tokens(summary.totalTokens)) tokens") }
                for (id, error) in store.errors { print("\(id): \(error)") }
                if let error = store.summaryError { print(error) }
                if let index = arguments.firstIndex(of: "--render"), arguments.indices.contains(index + 1) {
                    if arguments.contains("--cost") { store.metric = .cost }
                    if arguments.contains("--tokens") { store.metric = .tokens }
                    let host = NSHostingView(rootView: PanelView(store: store, close: {}))
                    let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: 600, height: 500), styleMask: .borderless, backing: .buffered, defer: false)
                    window.contentView = host; host.frame = NSRect(origin: .zero, size: host.fittingSize)
                    host.layoutSubtreeIfNeeded(); window.display()
                    if let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                        host.cacheDisplay(in: host.bounds, to: bitmap)
                        try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: arguments[index + 1]))
                    }
                }
                fflush(stdout); NSApplication.shared.terminate(nil)
            }
            return
        }
        if Bundle.main.bundleURL.pathExtension == "app",
           let feedURL = Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") as? String,
           !feedURL.isEmpty {
            updaterController = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        }
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        item.button?.image = AllotMark.menuBarImage()
        item.button?.target = self; item.button?.action = #selector(statusClick(_:))
        item.button?.toolTip = L.text("Allot · AI usage")
        item.button?.setAccessibilityLabel(L.text("Allot · AI usage"))
        popover.behavior = .transient; popover.animates = false
        let controller = NSHostingController(rootView: PopoverRoot(
            store: store, navigation: navigation, updater: updaterController,
            close: { [weak self] in self?.popover.performClose(nil) }))
        controller.sizingOptions = [.preferredContentSize]; popover.contentViewController = controller
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
        store.start()
        if arguments.contains("--show") || !UserDefaults.standard.bool(forKey: "t3-port-launched") { UserDefaults.standard.set(true, forKey: "t3-port-launched"); toggle() }
    }
    @objc private func statusClick(_ button: NSStatusBarButton) {
        guard let event = NSApp.currentEvent,
              event.type == .rightMouseDown ||
              (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
        else { toggle(); return }

        popover.performClose(nil)
        let menu = quickActions()
        button.highlight(true)
        defer { button.highlight(false) }
        let bottom = button.isFlipped ? button.bounds.maxY : button.bounds.minY
        menu.popUp(positioning: nil, at: NSPoint(x: button.bounds.minX, y: bottom), in: button)
    }

    func quickActions() -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false
        func add(_ title: String, _ action: Selector, key: String = "", enabled: Bool = true) {
            let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
            entry.target = self
            entry.isEnabled = enabled
        }
        add(L.text("Add account") + "…", #selector(showAccounts))
        add(L.text(store.refreshing ? "Updating…" : "Refresh usage"), #selector(refreshUsage),
            key: "r", enabled: store.canRefresh)
        menu.addItem(.separator())
        if let updaterController {
            add(L.text("Check for Updates") + "…", #selector(checkUpdates),
                enabled: updaterController.updater.canCheckForUpdates)
        }
        add(L.text("Quit") + " Allot", #selector(quit), key: "q")
        return menu
    }

    @objc private func refreshUsage() { Task { await store.refresh() } }
    @objc private func checkUpdates() { updaterController?.checkForUpdates(nil) }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func showAccounts() {
        navigation.accounts = true
        if !popover.isShown { presentPopover() }
    }
    @objc private func toggle() {
        if popover.isShown { popover.performClose(nil); return }
        navigation.accounts = false
        presentPopover()
    }
    private func presentPopover() {
        guard let button = item.button else { return }
        NSApplication.shared.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }
    @objc private func wake() { refreshUsage() }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { if !popover.isShown { toggle() }; return true }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

@MainActor @Observable private final class PopoverNavigation {
    var accounts = false
}

private struct PopoverRoot: View {
    let store: T3Store
    let navigation: PopoverNavigation
    let updater: SPUStandardUpdaterController?
    let close: () -> Void

    var body: some View {
        let showing = navigation.accounts
        PanelView(store: store, close: close, manageAccounts: { navigation.accounts = true })
            .opacity(showing ? 0 : 1)
            .allowsHitTesting(!showing)
            .accessibilityHidden(showing)
            .frame(minHeight: showing ? 520 : 0)
            .overlay {
                AccountsView(store: store, updaterController: updater,
                             back: { navigation.accounts = false }, close: close)
                    .opacity(showing ? 1 : 0)
                    .allowsHitTesting(showing)
                    .accessibilityHidden(!showing)
                    .disabled(!showing)
            }
            .background(Color.panel)
            .preferredColorScheme(.dark)
    }
}
