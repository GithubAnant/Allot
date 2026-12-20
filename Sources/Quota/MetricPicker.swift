import AppKit
import SwiftUI

struct MetricPicker: View {
    @Binding var selection: T3Metric

    var body: some View {
        HStack(spacing: 0) {
            ForEach(T3Metric.allCases) { metric in
                MetricSegment(metric: metric, selection: $selection)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(white: 0.045), in: RoundedRectangle(cornerRadius: 5))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L.text("Usage metric"))
    }
}

private struct MetricSegment: NSViewRepresentable {
    let metric: T3Metric
    @Binding var selection: T3Metric

    func makeNSView(context: Context) -> MetricButton {
        let button = MetricButton(frame: .zero)
        button.setButtonType(.radio)
        button.title = L.text(metric.rawValue)
        button.setAccessibilityLabel(button.title)
        button.focusRingType = .none
        button.target = button
        button.action = #selector(MetricButton.choose)
        return button
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: MetricButton, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 72, height: 30))
    }

    func updateNSView(_ button: MetricButton, context: Context) {
        button.onPress = { if selection != metric { selection = metric } }
        let state: NSControl.StateValue = selection == metric ? .on : .off
        if button.state != state { button.state = state; button.needsDisplay = true }
    }
}

private final class MetricButton: NSButton {
    var onPress: (() -> Void)?
    private var area: NSTrackingArea?
    private var hovered = false { didSet { needsDisplay = true } }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let area { removeTrackingArea(area) }
        let tracking = NSTrackingArea(rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited], owner: self)
        addTrackingArea(tracking)
        area = tracking
    }
    override func mouseEntered(with event: NSEvent) { hovered = true }
    override func mouseExited(with event: NSEvent) { hovered = false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { choose() }
    override func accessibilityPerformPress() -> Bool {
        guard isEnabled else { return false }
        choose()
        return true
    }
    @objc func choose() { if isEnabled { onPress?() } }
    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func draw(_ dirtyRect: NSRect) {
        let selected = state == .on
        if selected || hovered {
            NSColor(white: selected ? 0.13 : 0.095, alpha: 1).setFill()
            NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 2), xRadius: 4, yRadius: 4).fill()
        }
        let text = NSAttributedString(string: title, attributes: [
            .font: NSFont(name: "Geist-Regular", size: 12.1) ?? NSFont.systemFont(ofSize: 12.1),
            .foregroundColor: NSColor(white: selected ? 0.86 : (hovered ? 0.84 : 0.48), alpha: 1)
        ])
        let size = text.size()
        text.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2))
    }
}
