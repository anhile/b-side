import AppKit

/// A two-finger swipe to the right goes back, as in Safari and Finder:
/// from an artist, an album or a playlist to where it was opened from. It
/// does what the Back button does, so the view fades like a click on it
/// and nothing follows the finger (DESIGN.md, Motion). It never changes
/// pages: they are sections, not a deck.
/// The old window only: in the one-screen look it does nothing.
///
/// Read from the scroll events, the way AppKit's own back swipe is: only
/// while "Swipe between pages" in System Settings, Trackpad, is set to
/// scroll with two fingers (`isSwipeTrackingFromScrollEventsEnabled`).
/// The events go on to the view under the pointer; no view in the window
/// scrolls sideways, so a list never moves with the swipe.
@MainActor
enum SwipeBack {
    private static var monitor: Any?
    /// The gesture so far, in points: how far the fingers moved right, and
    /// up or down.
    private static var right: CGFloat = 0
    private static var vertical: CGFloat = 0
    /// False once the gesture has gone back, or turned out to be a scroll.
    private static var tracking = false

    /// How far the fingers move right before it counts.
    private static let distance: CGFloat = 60
    /// A gesture that moves this far up or down before it moves right is a
    /// scroll, and stays one.
    private static let scrollSlop: CGFloat = 10

    /// `back` goes back if there is somewhere to go and says whether it did.
    static func install(_ back: @escaping () -> Bool) {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            guard event.window === MainWindow.window,
                  event.hasPreciseScrollingDeltas,
                  NSEvent.isSwipeTrackingFromScrollEventsEnabled else { return event }
            // Momentum after the fingers lift has no phase, only a
            // momentum phase: it is ignored.
            if event.phase.contains(.began) {
                right = 0
                vertical = 0
                tracking = true
            }
            guard tracking, event.phase.contains(.changed) else {
                if event.phase.contains(.ended) || event.phase.contains(.cancelled) { tracking = false }
                return event
            }
            // With natural scrolling the content follows the fingers, and
            // the deltas say where the content goes; the fingers move the
            // same way. Without it, the other way.
            let sign: CGFloat = event.isDirectionInvertedFromDevice ? 1 : -1
            right += event.scrollingDeltaX * sign
            vertical += abs(event.scrollingDeltaY)
            if vertical > scrollSlop, vertical > abs(right) {
                tracking = false
            } else if right > distance, right > vertical * 2 {
                tracking = false
                _ = back()
            }
            return event
        }
    }
}
