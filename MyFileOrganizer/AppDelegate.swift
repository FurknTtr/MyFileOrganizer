//
//  AppDelegate.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import AppKit
import Observation
import SwiftUI

/// Uygulama arka planda (Dock simgesi olmadan) çalışır. Konteyner penceresi sadece
/// istendiğinde oluşturulur ve kapatılınca bellekten atılır.
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let organizer = DownloadsOrganizer()
    let launchAtLogin = LaunchAtLogin()
    let windowState = ContainerWindowState()

    private let hotKeys = GlobalHotKeys()
    private var containerWindow: NSWindow?
    private var isLaunchedAtLogin = false
    private var didReportHotKeyConflict = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Oturum açılışında sistemin gönderdiği açılış olayı ancak bu aşamada okunabilir.
        isLaunchedAtLogin = Self.currentLaunchIsLoginItem()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        organizer.start()
        observeErrors()

        hotKeys.onAction = { [weak self] action in self?.perform(action) }
        // ⌃⌥U her zaman açık; diğerleri Konteyner'ın durumuna göre açılıp kapanır.
        reportHotKeyConflicts(hotKeys.setEnabled(true, for: [.collect]))
        observeContainer()

        do {
            try launchAtLogin.enableOnFirstLaunch()
        } catch {
            organizer.lastError = String(localized: "Couldn't add MyFileOrganizer to Login Items: \(error.localizedDescription)")
        }

        // Kullanıcı uygulamayı kendisi açtıysa pencereyi göster; oturum açılışında sessiz kal.
        if !isLaunchedAtLogin {
            showContainerWindow()
        }
    }

    /// Uygulama zaten çalışırken Spotlight/Finder'dan tekrar açılırsa pencereyi göster.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showContainerWindow()
        return false
    }

    func showContainerWindow() {
        if containerWindow == nil {
            let hostingController = NSHostingController(
                rootView: ContentView(organizer: organizer, launchAtLogin: launchAtLogin, windowState: windowState)
            )
            hostingController.sceneBridgingOptions = [.all]

            let window = NSWindow(contentViewController: hostingController)
            window.setContentSize(NSSize(width: 640, height: 440))
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            containerWindow = window
        }
        NSApp.activate()
        containerWindow?.makeKeyAndOrderFront(nil)
    }

    /// Konteyner penceresini öne getirip Topla panelini açar.
    func showCollectPanel() {
        showContainerWindow()
        windowState.activeSheet = .collect
    }

    /// Konteyner penceresini öne getirip Adlandırarak Paketle panelini açar.
    func showNamedPackagePanel() {
        showContainerWindow()
        windowState.activeSheet = .namedPackage
    }

    func windowWillClose(_ notification: Notification) {
        containerWindow = nil
        windowState.activeSheet = nil
    }

    /// Konteyner kısayollarını sadece Konteyner'da dosya varken (menü çubuğu simgesi
    /// görünürken) açık tutar.
    private func observeContainer() {
        let hasItems = withObservationTracking {
            !organizer.containerItems.isEmpty
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeContainer() }
        }

        reportHotKeyConflicts(hotKeys.setEnabled(hasItems, for: GlobalHotKeys.containerActions))
    }

    private func reportHotKeyConflicts(_ failed: [GlobalHotKeys.Action]) {
        guard !failed.isEmpty, !didReportHotKeyConflict else { return }
        didReportHotKeyConflict = true
        organizer.lastError = String(localized: "Some shortcuts couldn't be enabled because another app is already using them.")
    }

    private func perform(_ action: GlobalHotKeys.Action) {
        switch action {
        case .newPackage:
            organizer.packAll(into: .new)
        case .addToLatestPackage:
            if let latest = organizer.latestPackage {
                organizer.packAll(into: .existing(latest))
            } else {
                NSSound.beep()
            }
        case .distribute:
            confirmAndDistribute(organizer)
        case .collect:
            showCollectPanel()
        case .packInOrder:
            showNamedPackagePanel()
        }
    }

    /// Pencere kapalıyken bir hata olursa (ör. otomatik dağıtım sırasında) pencereyi açar,
    /// böylece hata mesajı görünür.
    private func observeErrors() {
        withObservationTracking {
            _ = organizer.lastError
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                if self.organizer.lastError != nil { self.showContainerWindow() }
                self.observeErrors()
            }
        }
    }

    private static func currentLaunchIsLoginItem() -> Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == AEEventID(kAEOpenApplication)
        else { return false }
        return event.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue
            == OSType(keyAELaunchedAsLogInItem)
    }
}
