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
    private var motion: Timer?
    private(set) var hovered = -1 { didSet { if hovered != oldValue { needsDisplay = true } } }
    private(set) var indicator: CGFloat?

    func select(_ metric: T3Metric) {
        guard let index = T3Metric.allCases.firstIndex(of: metric) else { return }
        if selectedSegment != index { selectedSegment = index }
        if indicator == nil { indicator = CGFloat(index) }
        else if motion == nil && indicator != CGFloat(index) { moveIndicator(to: index) }
    }

    private func moveIndicator(to index: Int) {
        motion?.invalidate()
        motion = nil
        let end = CGFloat(index), start = indicator ?? end
        guard start != end, window?.isVisible == true,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            indicator = end
            needsDisplay = true
            return
        }
        let began = CACurrentMediaTime()
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self else { timer.invalidate(); return }
                let t = min(1, (CACurrentMediaTime() - began) / 0.09)
                self.indicator = end + (start - end) * pow(1 - t, 3)
                self.needsDisplay = true
                if t >= 1 { timer.invalidate(); self.motion = nil }
            }
        }
        motion = timer
        RunLoop.main.add(timer, forMode: .common)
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
        moveIndicator(to: selectedSegment)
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
        let surface = frame.insetBy(dx: 0.5, dy: 0.5)
        let track = NSBezierPath(roundedRect: surface, xRadius: 7, yRadius: 7)
        NSColor(white: 0.065, alpha: 1).setFill()
        track.fill()
        NSColor(white: 0.15, alpha: 1).setStroke()
        track.lineWidth = 0.5
        track.stroke()

        let width = frame.width / CGFloat(segmentCount)
        func slot(_ index: CGFloat) -> NSRect {
            NSRect(x: frame.minX + index * width, y: frame.minY, width: width, height: frame.height)
        }
        if control.hovered >= 0 && control.hovered < segmentCount && control.hovered != selectedSegment {
            NSColor(white: 0.105, alpha: 1).setFill()
            NSBezierPath(roundedRect: slot(CGFloat(control.hovered)).insetBy(dx: 2, dy: 2), xRadius: 5, yRadius: 5).fill()
        }
        let rect = slot(control.indicator ?? CGFloat(selectedSegment)).insetBy(dx: 2.5, dy: 2.5)
        let thumb = NSBezierPath(roundedRect: rect, xRadius: 5, yRadius: 5)
        NSColor(white: isHighlighted ? 0.24 : 0.19, alpha: 1).setFill()
        thumb.fill()
        NSColor(white: 0.31, alpha: 1).setStroke()
        thumb.lineWidth = 0.5
        thumb.stroke()

        for index in 0..<segmentCount {
            let selected = isSelected(forSegment: index)
            let rect = slot(CGFloat(index))
            let brightness: CGFloat = selected ? 1 : (control.hovered == index ? 0.94 : 0.72)
            let text = NSAttributedString(string: label(forSegment: index) ?? "", attributes: [
                .font: NSFont.systemFont(ofSize: 12.5, weight: selected ? .semibold : .medium),
                .foregroundColor: NSColor(white: brightness, alpha: 1)
            ])
            let size = text.size()
            text.draw(at: NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2))
        }
    }
}
