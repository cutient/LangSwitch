//
//  LangSwitchApp.swift
//  LangSwitch
//
//  Created by ANTON NIKEEV on 05.07.2023.
//

import AppKit
import ServiceManagement
import SwiftUI

@main
struct LangSwitchApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

/// Hosts the menu-bar status item and its menu. An AppKit `NSStatusItem`
/// is used (rather than SwiftUI `MenuBarExtra`) for reliable click handling.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {

    private let switcher = LanguageSwitcher()
    private let loginService = SMAppService.mainApp
    private var statusItem: NSStatusItem?
    private var launchAtLoginItem: NSMenuItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        switcher.startMonitoring()
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "globe", accessibilityDescription: "LangSwitch")
        item.menu = makeMenu()
        statusItem = item
    }

    func applicationWillTerminate(_ notification: Notification) {
        switcher.stopMonitoring()
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self

        addItem(to: menu, title: "About LangSwitch", action: #selector(showAbout))
        launchAtLoginItem = addItem(to: menu, title: "Launch at Login", action: #selector(toggleLaunchAtLogin))
        menu.addItem(.separator())
        addItem(to: menu, title: "Quit LangSwitch", action: #selector(quit), key: "q")

        return menu
    }

    @discardableResult
    private func addItem(to menu: NSMenu, title: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
        return item
    }

    // Refresh the checkmark each time the menu opens (status can change externally).
    func menuNeedsUpdate(_ menu: NSMenu) {
        let status = loginService.status
        launchAtLoginItem?.state = status == .enabled ? .on : .off
        launchAtLoginItem?.title = status == .requiresApproval
            ? "Launch at Login — Approve in System Settings…"
            : "Launch at Login"
    }

    @objc private func showAbout() {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let credits = NSAttributedString(
            string: "2026 Fork by cutient",
            attributes: [.paragraphStyle: style, .foregroundColor: NSColor.labelColor,
                         .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)]
        )
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            try LoginItem.toggle(
                status: { loginService.status },
                register: { try loginService.register() },
                unregister: { try loginService.unregister() },
                openSettings: { SMAppService.openSystemSettingsLoginItems() }
            )
        } catch {
            showLoginError(error.localizedDescription)
        }
    }

    private func showLoginError(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "Couldn’t update Launch at Login"
        alert.informativeText = message
        NSApp.activate()
        alert.runModal()
    }

    @objc private func quit() {
        NSApplication.shared.terminate(nil)
    }
}
