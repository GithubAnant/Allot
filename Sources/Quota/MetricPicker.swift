import AppKit
import SwiftUI

struct MetricPicker: NSViewRepresentable {
    @Binding var selection: T3Metric
    func makeNSView(context: Context) -> MetricControl { MetricControl(frame: .zero) }
    func updateNSView(_ control: MetricControl, context: Context) {
        control.onSelection = { selection = $0 }
        control.select(selection)
    }
}

final class MetricControl: NSSegmentedControl {
    var onSelection: ((T3Metric) -> Void)?
    private var hoverArea: NSTrackingArea?
    private(set) var hovered = -1 { didSet { if hovered != oldValue { needsDisplay = true } } }

    func select(_ metric: T3Metric) {
        guard let index = T3Metric.allCases.firstIndex(of: metric) else { return }
        guard selectedSegment != index else { return }
        selectedSegment = index
        needsDisplay = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverArea { removeTrackingArea(hoverArea) }
        let area = NSTrackingArea(rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseMoved, .mouseEnteredAndExited], owner: self)
        addTrackingArea(area)
        hoverArea = area
    }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // Match the full-width slots drawn by MetricCell and commit on press.
    override func mouseDown(with event: NSEvent) {
        guard isEnabled, bounds.width > 0 else { return }
        let point = convert(event.locationInWindow, from: nil)
        guard bounds.contains(point) else { return }
        let index = Int(point.x / bounds.width * CGFloat(segmentCount))
        guard index != selectedSegment else { return }
        selectedSegment = index
        changed()
    }

    override func mouseEntered(with event: NSEvent) { mouseMoved(with: event) }
    override func mouseMoved(with event: NSEvent) {
        guard bounds.width > 0 else { return }
        hovered = Int(convert(event.locationInWindow, from: nil).x / bounds.width * CGFloat(segmentCount))
    }
    override func mouseExited(with event: NSEvent) { hovered = -1 }

    override init(frame: NSRect) {
        super.init(frame: frame)
        cell = MetricCell(textCell: "")
        segmentCount = T3Metric.allCases.count
        for (index, metric) in T3Metric.allCases.enumerated() {
            setLabel(L.text(metric.rawValue), forSegment: index)
            setToolTip(L.text(metric.rawValue), forSegment: index)
        }
        trackingMode = .selectOne
        segmentStyle = .rounded
        segmentDistribution = .fillEqually
        font = NSFont(name: "Geist-Regular", size: 12.1) ?? .systemFont(ofSize: 12.1)
        focusRingType = .none
        target = self; action = #selector(changed)
        setAccessibilityLabel(L.text("Usage metric"))
    }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    @objc private func changed() {
        guard T3Metric.allCases.indices.contains(selectedSegment) else { return }
        needsDisplay = true
        onSelection?(T3Metric.allCases[selectedSegment])
    }
    override func resetCursorRects() {
        super.resetCursorRects()
        if isEnabled { addCursorRect(bounds, cursor: .pointingHand) }
    }
}

private final class MetricCell: NSSegmentedCell {
    override func draw(withFrame frame: NSRect, in controlView: NSView) {
        guard segmentCount > 0, let control = controlView as? MetricControl else { return }
        // One selection drives both the text and fill, including rapid reversals.
        NSColor(white: 0.055, alpha: 1).setFill()
        NSBezierPath(roundedRect: frame, xRadius: 6, yRadius: 6).fill()
        let width = frame.width / CGFloat(segmentCount)
        for index in 0..<segmentCount {
            let selected = index == selectedSegment
            let rect = NSRect(x: frame.minX + CGFloat(index) * width, y: frame.minY, width: width, height: frame.height)
            if selected || control.hovered == index {
                NSColor(white: selected ? 0.14 : 0.095, alpha: 1).setFill()
                NSBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), xRadius: 4, yRadius: 4).fill()
            }
            let brightness: CGFloat = selected ? 1 : (control.hovered == index ? 0.94 : 0.68)
            let text = NSAttributedString(string: label(forSegment: index) ?? "", attributes: [
                .font: NSFont.systemFont(ofSize: 12.5, weight: .medium),
                .foregroundColor: NSColor(white: brightness, alpha: 1)
            ])
            let size = text.size()
            text.draw(at: NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2))
        }
    }
}
