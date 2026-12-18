import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  private let store = ReviewStore()
  private var statusItemController: StatusItemController?

  func applicationDidFinishLaunching(_ notification: Notification) {
    statusItemController = StatusItemController(store: store)
    store.start()
  }

  /// Opening the app again while it's running (from Finder or Spotlight) shows the popover.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    statusItemController?.showPopover()
    return false
  }
}
