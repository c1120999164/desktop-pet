import AppKit
import SwiftUI

final class PetPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: PetPanel?
    private var hosting: NSHostingView<PianistView>?
    private var statusItem: NSStatusItem?
    private var mouseTimer: Timer?
    private let model = PetModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildPanel()
        buildStatusItem()
        model.start()
        startMousePassthrough()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func buildPanel() {
        let screen = Self.preferredScreen().visibleFrame
        let panel = PetPanel(
            contentRect: screen,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isReleasedWhenClosed = false
        panel.ignoresMouseEvents = true

        let hosting = NSHostingView(rootView: PianistView(model: model))
        hosting.frame = NSRect(origin: .zero, size: screen.size)
        hosting.wantsLayer = true
        hosting.layer?.backgroundColor = NSColor.clear.cgColor
        panel.contentView = hosting
        panel.sharingType = .readOnly
        panel.orderFrontRegardless()
        self.panel = panel
        self.hosting = hosting
        model.setStage(screen.size)
    }

    private func startMousePassthrough() {
        mouseTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.updateMousePassthrough()
        }
        if let mouseTimer {
            RunLoop.main.add(mouseTimer, forMode: .common)
        }
    }

    private func updateMousePassthrough() {
        guard let panel, let hosting, panel.isVisible else { return }
        let screenPoint = NSEvent.mouseLocation
        let windowPoint = panel.convertPoint(fromScreen: screenPoint)
        let local = hosting.convert(windowPoint, from: nil)
        let point = CGPoint(x: local.x, y: local.y)
        let role = model.role(at: point)
        model.hoveredRole = role
        panel.ignoresMouseEvents = role == nil
    }

    private static func preferredScreen() -> NSScreen {
        let mouse = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) {
            return screen
        }
        return NSScreen.main ?? NSScreen.screens[0]
    }

    private func buildStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "🎸"
        item.button?.toolTip = "桌面乐队"

        let menu = NSMenu()
        menu.addItem(withTitle: "显示 / 隐藏", action: #selector(toggleVisible), keyEquivalent: "")
        menu.addItem(withTitle: "solo一段", action: #selector(soloOnce), keyEquivalent: "")
        menu.addItem(NSMenuItem.separator())
        menu.addItem(withTitle: "退出", action: #selector(quit), keyEquivalent: "q")
        menu.items.forEach { $0.target = self }
        item.menu = menu
        statusItem = item
    }

    @objc private func toggleVisible() {
        guard let panel else { return }
        if panel.isVisible {
            panel.orderOut(nil)
        } else {
            panel.orderFrontRegardless()
        }
    }

    @objc private func soloOnce() {
        let role = model.hoveredRole ?? model.actors.min(by: {
            hypot($0.x - model.stageSize.width, $0.y - model.stageSize.height) <
            hypot($1.x - model.stageSize.width, $1.y - model.stageSize.height)
        })?.role
        model.startSolo(role)
        panel?.orderFrontRegardless()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
