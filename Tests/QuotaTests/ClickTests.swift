import AppKit
import SwiftUI
import XCTest
@testable import Quota

final class ClickTests: XCTestCase {
    @MainActor func testMetricCommitsOnPressWithoutWaitingForRelease() throws {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 210, height: 28), styleMask: .borderless, backing: .buffered, defer: false)
        let store = T3Store()
        let host = NSHostingView(rootView: MetricPicker(selection: Binding(
            get: { store.metric }, set: { store.metric = $0 }
        )))
        window.contentView = host
        host.frame = NSRect(x: 0, y: 0, width: 210, height: 28)
        host.layoutSubtreeIfNeeded()
        for x in [1, 69, 70, 139, 140, 209, 108, 36] {
            let press = try XCTUnwrap(NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: x, y: 15), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1))
            let target = try XCTUnwrap(host.hitTest(press.locationInWindow))
            target.mouseDown(with: press)
            XCTAssertEqual(store.metric, T3Metric.allCases[x / 70])
        }
    }
}
