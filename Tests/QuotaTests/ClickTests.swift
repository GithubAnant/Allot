import AppKit
import XCTest
@testable import Quota

final class ClickTests: XCTestCase {
    @MainActor func testMetricCommitsOnPressWithoutWaitingForRelease() throws {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 216, height: 30), styleMask: .borderless, backing: .buffered, defer: false)
        let control = MetricControl(frame: NSRect(x: 0, y: 0, width: 216, height: 30))
        window.contentView = control
        control.select(.limits)
        var selections: [T3Metric] = []
        control.onSelection = { selections.append($0) }
        for x in [1, 71, 72, 143, 144, 215, 108, 36] {
            let press = try XCTUnwrap(NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: x, y: 15), modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1))
            control.mouseDown(with: press)
            XCTAssertEqual(control.selectedSegment, x / 72)
        }
        XCTAssertEqual(selections, [.cost, .tokens, .limits, .tokens, .cost])
    }
}
