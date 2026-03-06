import SwiftUI
import AppKit

@main
struct PromptScoutApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

// MARK: - AppDelegate

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private let controller = PromptController()
    private var outsideClickMonitor: Any?

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupStatusItem()
        setupPopover()
    }

    func applicationWillTerminate(_ notification: Notification) {
        removeOutsideClickMonitor()
    }

    // MARK: - Status item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        button.image = NSImage(
            systemSymbolName: "magnifyingglass.circle.fill",
            accessibilityDescription: "Prompt Scout"
        )
        button.action = #selector(togglePopover)
        button.target = self
    }

    // MARK: - Popover

    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(
            width: Constants.UI.popoverWidth,
            height: Constants.UI.popoverHeight
        )
        popover.behavior = .applicationDefined
        popover.animates = true
        popover.delegate = self                          // ← we control ALL closing

        popover.contentViewController = NSHostingController(
            rootView: MainPromptScoutView(onClose: { [weak self] in self?.closePopover() })
                .environmentObject(controller)
        )
    }

    @objc func togglePopover(_ sender: AnyObject?) {
        popover.isShown ? closePopover() : openPopover()
    }

    private func openPopover() {
        guard let button = statusItem.button else { return }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        // Make this app active so text fields receive keyboard events + Cmd+V paste
        NSApp.activate(ignoringOtherApps: true)
        addOutsideClickMonitor()
    }

    /// Uses `popover.close()` directly — this bypasses `popoverShouldClose`,
    /// so our explicit close always works even though the delegate blocks everything else.
    private func closePopover() {
        popover.close()
        removeOutsideClickMonitor()
    }

    // MARK: - NSPopoverDelegate

    /// Block every automatic close attempt from AppKit/SwiftUI.
    /// The only way the popover closes is via our explicit `closePopover()` call.
    /// This prevents:
    ///  • TextEditor/TextField focus stealing dismissing the popover
    ///  • Sheet presentation triggering a close
    ///  • Any other AppKit heuristic that would normally dismiss it
    func popoverShouldClose(_ popover: NSPopover) -> Bool {
        return false
    }

    // MARK: - Outside-click monitor

    private func addOutsideClickMonitor() {
        guard outsideClickMonitor == nil else { return }

        // `addGlobalMonitorForEvents` only fires for clicks in OTHER applications,
        // never for clicks inside our own windows (text areas, buttons, etc.).
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            guard let self, self.popover.isShown else { return }
            // Global monitor only fires for OTHER apps' clicks, so this is safe:
            // clicking inside our own popover or any open sheet never reaches here.
            // Clicking in any other app → close everything (popover + any open sheet).
            self.closePopover()
        }
    }

    private func removeOutsideClickMonitor() {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }
}
