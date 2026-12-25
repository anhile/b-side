import AppKit
import SwiftUI

/// Where a view is on the screen, for what AppKit opens next to it.
@MainActor
final class ScreenAnchor {
    fileprivate weak var view: NSView?

    var center: NSPoint? {
        guard let view, let window = view.window else { return nil }
        return window.convertPoint(toScreen: view.convert(NSPoint(x: view.bounds.midX, y: view.bounds.midY), to: nil))
    }
}

/// Behind the view whose place is asked for.
struct ScreenAnchorView: NSViewRepresentable {
    let anchor: ScreenAnchor

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.setAccessibilityElement(false)
        anchor.view = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) { anchor.view = view }
}
