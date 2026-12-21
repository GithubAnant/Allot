import XCTest
import AppKit
import SwiftUI
import CoreText
@testable import Quota

final class DocumentationScreenshots: XCTestCase {
    @MainActor func testRenderPublicScreenshots() throws {
        guard let destination = ProcessInfo.processInfo.environment["QUOTA_SCREENSHOT_DIRECTORY"] else {
            throw XCTSkip("Set QUOTA_SCREENSHOT_DIRECTORY to render documentation fixtures.")
        }
        if let language = ProcessInfo.processInfo.environment["ALLOT_SCREENSHOT_LANGUAGE"] {
            UserDefaults.standard.setVolatileDomain(["AppleLanguages": [language], "AppleLocale": language], forName: UserDefaults.argumentDomain)
        }
        _ = NSApplication.shared
        if let font = QuotaResources.bundle.url(forResource: "Geist-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil)
        }
        let directory = URL(fileURLWithPath: destination)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let source = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = T3Store(source: T3Source(directory: source))
        store.accounts = []; store.limitAccounts = [:]; store.errors = [:]; store.notices = []
        store.historyDate = nil; store.summaryError = nil
        let now = Date()
        func window(_ id: String, _ label: String, _ remaining: Double, _ hours: Double, _ pace: Double, credits: Int = 0, description: String? = nil) -> T3PoolWindow {
            let segment = T3Segment(key: "sample", name: "Example account", remaining: remaining, used: 100 - remaining, pace: pace,
                reset: T3Date.iso(now.addingTimeInterval(hours * 3600 + 30)), resetLabel: nil, refill: 100 - remaining, credits: credits)
            return T3PoolWindow(id: id, label: label, description: description, remaining: remaining, pace: nil, segments: [segment])
        }
        store.pools = [
            T3Pool(driver: "codex", windows: [window("secondary", "Weekly", 86, 151, 81, credits: 2)]),
            T3Pool(driver: "claudeAgent", windows: [window("seven_day", "Weekly", 72, 148, 76), window("seven_day_opus", "Weekly · Opus", 61, 148, 76)]),
            T3Pool(driver: "cursor", windows: [window("autoPercentUsed", "Cursor Models", 93, 477, 69, description: "Grok, Composer, and Auto use this allowance."), window("apiPercentUsed", "Other Models", 0, 477, 69)])
        ]
        if ProcessInfo.processInfo.environment["ALLOT_SCREENSHOT_ACCOUNTS"] == "3" {
            for p in store.pools.indices where store.pools[p].driver != "cursor" {
                for w in store.pools[p].windows.indices {
                    let original = store.pools[p].windows[w].segments[0]!
                    store.pools[p].windows[w].segments = ["Personal", "Work", "Studio"].enumerated().map { index, name in
                        var segment = original
                        segment.key = name; segment.name = name
                        segment.remaining = max(0, original.remaining - Double(index * 14))
                        segment.used = 100 - segment.remaining; segment.refill = segment.used
                        return segment
                    }
                    let segments = store.pools[p].windows[w].segments.compactMap { $0 }
                    store.pools[p].windows[w].remaining = (segments.reduce(0) { $0 + $1.remaining } / Double(segments.count)).rounded()
                }
            }
        }
        let cost = 138.42, tokens = 12_800_000.0
        store.summary = T3Summary(costUsd: cost, totalTokens: tokens, records: 1200, sessions: 45, providers: [
            T3ProviderTotals(provider: "codex", costUsd: 55.4, totalTokens: 4_200_000, records: 400, sessions: 14, costShare: 55.4 / cost, tokenShare: 4_200_000 / tokens),
            T3ProviderTotals(provider: "claude", costUsd: 77.42, totalTokens: 7_900_000, records: 650, sessions: 22, costShare: 77.42 / cost, tokenShare: 7_900_000 / tokens),
            T3ProviderTotals(provider: "cursor", costUsd: 5.6, totalTokens: 700_000, records: 150, sessions: 9, costShare: 5.6 / cost, tokenShare: 700_000 / tokens)
        ], models: [
            T3ModelTotals(model: "gpt-5.1-codex", provider: "codex", costUsd: 55.4, totalTokens: 4_200_000, unpricedRecords: 0, records: 400),
            T3ModelTotals(model: "claude-sonnet-4-5", provider: "claude", costUsd: 64.27, totalTokens: 6_100_000, unpricedRecords: 0, records: 500),
            T3ModelTotals(model: "claude-haiku-4-5", provider: "claude", costUsd: 13.15, totalTokens: 1_800_000, unpricedRecords: 0, records: 150),
            T3ModelTotals(model: "composer-1", provider: "cursor", costUsd: 5.6, totalTokens: 700_000, unpricedRecords: 0, records: 150)
        ], costQuality: T3CostQuality(providerReportedShare: 0.08, modelPricedShare: 0.92, unpricedShare: 0, cacheSavingsUsd: 12.8))
        if ProcessInfo.processInfo.environment["ALLOT_CAPTURE_MENU_BAR"] == "1" {
            try captureMenuBar(store, directory: directory)
            return
        }
        for metric in T3Metric.allCases {
            store.metric = metric
            let host = NSHostingView(rootView: PanelView(store: store, close: {}))
            let window = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: 400, height: 700), styleMask: .borderless, backing: .buffered, defer: false)
            window.contentView = host
            host.frame = NSRect(origin: .zero, size: host.fittingSize)
            XCTAssertEqual(host.frame.width, 400)
            XCTAssertLessThanOrEqual(host.frame.height, 740)
            host.layoutSubtreeIfNeeded(); window.display()
            let bitmap = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
            host.cacheDisplay(in: host.bounds, to: bitmap)
            let png = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            try png.write(to: directory.appendingPathComponent(metric.rawValue.lowercased() + ".png"))
        }
        store.accounts = [T3Provider.codex, .claude].flatMap { provider in
            ["Personal", "Work", "Studio"].map { name in T3Account(id: provider.rawValue + name, provider: provider, name: name) }
        }
        let accountsHost = NSHostingView(rootView: AccountsView(store: store, back: {}, close: {}).frame(width: 400, height: 520))
        let accountsWindow = NSWindow(contentRect: NSRect(x: -10000, y: -10000, width: 400, height: 520), styleMask: .borderless, backing: .buffered, defer: false)
        accountsWindow.contentView = accountsHost
        accountsHost.frame = NSRect(origin: .zero, size: accountsHost.fittingSize)
        accountsHost.layoutSubtreeIfNeeded(); accountsWindow.display()
        XCTAssertEqual(accountsHost.frame.size, NSSize(width: 400, height: 520))
        let accountsBitmap = try XCTUnwrap(accountsHost.bitmapImageRepForCachingDisplay(in: accountsHost.bounds))
        accountsHost.cacheDisplay(in: accountsHost.bounds, to: accountsBitmap)
        try XCTUnwrap(accountsBitmap.representation(using: .png, properties: [:])).write(to: directory.appendingPathComponent("accounts.png"))
    }

    /// Capture the actual status item and NSPopover with documentation fixtures.
    /// A temporary wallpaper window keeps other apps out of the shot.
    @MainActor private func captureMenuBar(_ store: T3Store, directory: URL) throws {
        NSApp.setActivationPolicy(.accessory)
        func pump(_ duration: TimeInterval) {
            let end = Date().addingTimeInterval(duration)
            while Date() < end {
                if let event = NSApp.nextEvent(matching: .any, until: end, inMode: .default, dequeue: true) {
                    NSApp.sendEvent(event)
                }
                NSApp.updateWindows()
            }
        }
        let screen = try XCTUnwrap(NSScreen.screens.first)
        let wallpaper = try XCTUnwrap(NSImage(contentsOfFile: "/System/Library/CoreServices/DefaultDesktop.heic"))
        final class DesktopWindow: NSWindow { override var canBecomeKey: Bool { true } }
        let backdrop = DesktopWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false)
        let view = NSImageView(frame: screen.frame)
        view.image = wallpaper
        view.imageScaling = .scaleAxesIndependently
        backdrop.contentView = view
        backdrop.level = .floating
        NSApp.activate(ignoringOtherApps: true)
        backdrop.makeKeyAndOrderFront(nil)
        pump(0.25)
        let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] ?? []
        let anchor = try XCTUnwrap(windows.compactMap { window -> CGRect? in
            guard let owner = window[kCGWindowOwnerName as String] as? String, ["Allot","Quota"].contains(owner),
                  let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds), rect.minY == 0, rect.width < 80,
                  rect.midX < screen.frame.width else { return nil }
            return CGRect(x: rect.minX, y: screen.frame.height - rect.height, width: rect.width, height: rect.height)
        }.first)
        let popover = NSPopover()
        popover.animates = false
        let host = NSHostingController(rootView: PanelView(store: store, close: {}))
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host
        defer {
            popover.close()
            backdrop.orderOut(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
        guard anchor.midX > screen.frame.minX + 245, anchor.midX < screen.frame.maxX - 220 else { throw UsageFailure("Menu item off screen") }
        let x = Int(anchor.midX) - 245
        let width = min(Int(screen.frame.maxX) - x, 830)
        let y = Int(NSScreen.screens[0].frame.height - screen.frame.maxY)
        for metric in [T3Metric.limits, .cost, .tokens] {
            store.metric = metric
            if !popover.isShown { popover.show(relativeTo: anchor, of: view, preferredEdge: .minY) }
            pump(1.6)
            let frame = try XCTUnwrap(host.view.window?.frame)
            print("Menu capture:", anchor, frame, x, width)
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            task.arguments = ["-x", "-R\(x),\(y),\(width),760", directory.appendingPathComponent(metric.rawValue.lowercased()+".png").path]
            try task.run()
            task.waitUntilExit()
            XCTAssertEqual(task.terminationStatus, 0)
        }
    }
}
