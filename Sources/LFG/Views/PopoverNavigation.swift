import Observation

/// Which panel the popover is showing. It lives outside the view so the menu bar item can
/// send the popover back to the queue whenever it closes.
@Observable
@MainActor
final class PopoverNavigation {
  var panel = Panel.queue

  func reset() {
    panel = .queue
  }
}
