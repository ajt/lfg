import AppKit
import SwiftUI

/// Owns the menu bar item: the icon and red badge, the popover, and the right-click menu.
@MainActor
final class StatusItemController: NSObject {
  private let store: ReviewStore
  private let updater: AppUpdater
  private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  private let popover = NSPopover()
  private let navigation = PopoverNavigation()
  private let badgeView = NSImageView()
  private var badgeTrailing: NSLayoutConstraint?
  private var badgeTop: NSLayoutConstraint?
  private var outsideClickMonitor: Any?
  private var escapeMonitor: Any?

  init(store: ReviewStore, updater: AppUpdater) {
    self.store = store
    self.updater = updater
    super.init()

    let hosting = NSHostingController(
      rootView: PopoverView(
        store: store,
        updater: updater,
        navigation: navigation,
        close: { [weak self] in self?.popover.performClose(nil) }
      )
    )
    hosting.sizingOptions = .preferredContentSize
    popover.contentViewController = hosting
    popover.behavior = .transient
    popover.animates = true
    popover.delegate = self

    if let button = statusItem.button {
      button.target = self
      button.action = #selector(didClick)
      button.sendAction(on: [.leftMouseUp, .rightMouseUp])

      // The button centres its image, so pin the badge relative to the button's centre.
      badgeView.translatesAutoresizingMaskIntoConstraints = false
      badgeView.isHidden = true
      button.addSubview(badgeView)
      let trailing = badgeView.trailingAnchor.constraint(equalTo: button.centerXAnchor)
      let top = badgeView.topAnchor.constraint(equalTo: button.centerYAnchor)
      NSLayoutConstraint.activate([trailing, top])
      badgeTrailing = trailing
      badgeTop = top
    }

    store.didChange = { [weak self] in self?.render() }
    render()
  }

  // MARK: - Rendering

  private func render() {
    guard let button = statusItem.button else { return }
    let count = store.pullRequests.count

    // The badge is a separate view over the wordmark: the wordmark is a template image
    // the menu bar tints, and the badge has to stay red.
    if count > 0 {
      let badge = StatusIcon.badge(count: count)
      let wordmark = StatusIcon.wordmark(badgeSize: badge.size)
      button.image = wordmark
      badgeView.image = badge
      badgeView.isHidden = false
      badgeTrailing?.constant = wordmark.size.width / 2
      badgeTop?.constant = -wordmark.size.height / 2
    } else {
      button.image = StatusIcon.wordmark(badgeSize: nil)
      badgeView.isHidden = true
    }
    button.imagePosition = .imageOnly

    // A dimmed icon means LFG can't currently see GitHub.
    button.appearsDisabled = store.failure != nil

    let summary: String
    if store.failure != nil {
      summary = "LFG: can't reach GitHub"
    } else if count == 0 {
      summary = "LFG: nothing waiting on you"
    } else if count == 1 {
      summary = "LFG: 1 review waiting"
    } else {
      summary = "LFG: \(count) reviews waiting"
    }
    button.toolTip = summary
    button.setAccessibilityLabel(summary)
  }

  // MARK: - Actions

  @objc private func didClick() {
    if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
      showMenu()
    } else {
      togglePopover()
    }
  }

  private func togglePopover() {
    if popover.isShown {
      popover.performClose(nil)
    } else {
      showPopover()
    }
  }

  func showPopover() {
    guard let button = statusItem.button, !popover.isShown else { return }

    // A menu bar app isn't the active app when its item is clicked. Until it is, the
    // popover's window can't be key: the first click inside it is swallowed activating
    // the app, and Escape and clicks elsewhere never reach it.
    NSApp.activate(ignoringOtherApps: true)
    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    popover.contentViewController?.view.window?.makeKey()
    startDismissMonitors()

    let isStale = store.lastUpdated.map { $0.timeIntervalSinceNow < -15 } ?? true
    if isStale {
      Task { await store.refresh() }
    }
  }

  // MARK: - Dismissal

  /// Closes the popover on a click anywhere outside the app, or on Escape. The popover's own
  /// transient behaviour misses these whenever macOS declines to make the app active.
  private func startDismissMonitors() {
    stopDismissMonitors()

    outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
      matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
    ) { [weak self] _ in
      Task { @MainActor in self?.popover.performClose(nil) }
    }

    escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
      // Only Escape typed into the popover closes it; an open file panel keeps its own.
      guard
        event.keyCode == Self.escapeKeyCode,
        let self,
        popover.isShown,
        event.window === popover.contentViewController?.view.window
      else { return event }
      popover.performClose(nil)
      return nil
    }
  }

  private func stopDismissMonitors() {
    for monitor in [outsideClickMonitor, escapeMonitor] {
      if let monitor {
        NSEvent.removeMonitor(monitor)
      }
    }
    outsideClickMonitor = nil
    escapeMonitor = nil
  }

  private static let escapeKeyCode: UInt16 = 53

  private func showMenu() {
    let menu = NSMenu()
    menu.addItem(item("Refresh Now", action: #selector(didChooseRefresh), key: "r"))
    menu.addItem(item("Open Review Requests on GitHub", action: #selector(didChooseOpenGitHub), key: ""))
    menu.addItem(.separator())
    let updateTitle = updater.availableVersion.map { "Install LFG \($0)…" } ?? "Check for Updates…"
    menu.addItem(item(updateTitle, action: #selector(didChooseCheckForUpdates), key: ""))
    menu.addItem(.separator())
    menu.addItem(item("Quit LFG", action: #selector(didChooseQuit), key: "q"))

    // Assigning the menu only for this click keeps left-click free for the popover.
    statusItem.menu = menu
    statusItem.button?.performClick(nil)
    statusItem.menu = nil
  }

  private func item(_ title: String, action: Selector, key: String) -> NSMenuItem {
    let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
    item.target = self
    return item
  }

  @objc private func didChooseRefresh() {
    Task { await store.refresh() }
  }

  @objc private func didChooseOpenGitHub() {
    guard let url = URL(string: "https://github.com/pulls/review-requested") else { return }
    NSWorkspace.shared.open(url)
  }

  @objc private func didChooseCheckForUpdates() {
    updater.checkForUpdates()
  }

  @objc private func didChooseQuit() {
    NSApp.terminate(nil)
  }
}

extension StatusItemController: NSMenuItemValidation {
  func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
    // Sparkle ignores a second check while one is running, so don't offer one.
    menuItem.action != #selector(didChooseCheckForUpdates) || updater.canCheckForUpdates
  }
}

extension StatusItemController: NSPopoverDelegate {
  func popoverDidClose(_ notification: Notification) {
    stopDismissMonitors()
    // Settings and the ignored list are detours: reopening always starts at the queue.
    navigation.reset()
  }
}
