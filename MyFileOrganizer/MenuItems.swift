//
//  MenuItems.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import AppKit
import SwiftUI

/// Onay ya da bilgi mesajını AppKit uyarısıyla gösterir. Menü çubuğu menüsünün içinden
/// SwiftUI onay penceresi açılamadığı için hem pencerede hem menüde bu kullanılır.
/// `confirmTitle` verilirse onay sorar ve kullanıcının onaylayıp onaylamadığını döner.
/// Metinlerin çağıran tarafta zaten çevrilmiş olması beklenir.
@discardableResult
func showAlert(_ message: String, informativeText: String, confirmTitle: String? = nil) -> Bool {
    NSApp.activate()
    let alert = NSAlert()
    alert.messageText = message
    alert.informativeText = informativeText
    if let confirmTitle {
        alert.addButton(withTitle: confirmTitle)
        alert.addButton(withTitle: String(localized: "Cancel"))
    } else {
        alert.addButton(withTitle: String(localized: "OK"))
    }
    return alert.runModal() == .alertFirstButtonReturn && confirmTitle != nil
}

/// Inbox penceresi ve menü çubuğu tarafından paylaşılan paket seçenekleri.
struct PackageMenuItems: View {
    let organizer: DownloadsOrganizer
    /// Pack in Order panelini açar.
    let onPackInOrder: () -> Void

    var body: some View {
        // Pakete ekleme seçenekleri Inbox'ta dosya varken anlamlı.
        Group {
            // Kısayollar menüde seçeneklerin yanında gösterilir; sistem genelinde
            // GlobalHotKeys tarafından da yakalanır.
            Button("New Package", systemImage: "plus") {
                organizer.packAll(into: .new)
            }
            .keyboardShortcut("p", modifiers: [.control, .option])
            Button("Pack in Order…", systemImage: "list.number") {
                onPackInOrder()
            }
            .keyboardShortcut("i", modifiers: [.control, .option])
            if let latest = organizer.latestPackage {
                Button("Add to Last Package (\(latest.name))", systemImage: "clock.arrow.circlepath") {
                    organizer.packAll(into: .existing(latest))
                }
                .keyboardShortcut("o", modifiers: [.control, .option])
                Menu("Add to Package", systemImage: "folder") {
                    ForEach(organizer.packages.reversed()) { jobPackage in
                        Button(jobPackage.name) {
                            organizer.packAll(into: .existing(jobPackage))
                        }
                    }
                }
            }
        }
        .disabled(organizer.containerItems.isEmpty)

        if !organizer.packages.isEmpty {
            Divider()
            Menu("Distribute Package", systemImage: "square.grid.2x2") {
                ForEach(organizer.packages.reversed()) { jobPackage in
                    Button(jobPackage.name) {
                        confirmDistribute(jobPackage)
                    }
                }
            }
        }
    }

    private func confirmDistribute(_ jobPackage: JobPackage) {
        let count = organizer.distributableFileCount(in: jobPackage)
        guard count > 0 else {
            showAlert(
                String(localized: "There are no files to distribute in “\(jobPackage.name)”."),
                informativeText: String(localized: "Subfolders in a package are left untouched.")
            )
            return
        }

        // "file/files" sayıya göre otomatik çekimlensin diye AttributedString kullanılır.
        let message = AttributedString(localized: "Distribute ^[\(count) file](inflect: true) from “\(jobPackage.name)”?")
        let confirmed = showAlert(
            String(message.characters),
            informativeText: String(localized: "Files will be moved into Shelves by type. Subfolders stay in the package; if the package becomes empty, it is moved to the Trash."),
            confirmTitle: String(localized: "Distribute")
        )
        if confirmed {
            organizer.distributePackage(jobPackage)
        }
    }
}

/// Inbox penceresi ve menü çubuğu tarafından paylaşılan ayarlar.
struct SettingsToggles: View {
    @Bindable var organizer: DownloadsOrganizer
    let launchAtLogin: LaunchAtLogin

    var body: some View {
        Toggle("Collect New Downloads into Inbox", isOn: $organizer.isAutoCollectEnabled)
        Toggle(
            "Launch at Login",
            isOn: Binding(
                get: { launchAtLogin.isEnabled },
                set: { enabled in
                    do {
                        try launchAtLogin.setEnabled(enabled)
                    } catch {
                        organizer.lastError = String(localized: "Couldn't change the Launch at Login setting: \(error.localizedDescription)")
                    }
                }
            )
        )
    }
}

/// Inbox doluyken menü çubuğunda açılan menü.
struct MenuBarContent: View {
    let organizer: DownloadsOrganizer
    let launchAtLogin: LaunchAtLogin
    let openContainer: () -> Void
    let openCollect: () -> Void
    let openNamedPackage: () -> Void

    var body: some View {
        Text("^[\(organizer.containerItems.count) file](inflect: true) in Inbox")
        if let date = organizer.autoDistributeDate {
            Text("Auto-distribute at \(date.formatted(date: .omitted, time: .shortened))")
        }

        Divider()

        Button("Distribute…", systemImage: "square.grid.2x2") {
            confirmAndDistribute(organizer)
        }
        .keyboardShortcut("l", modifiers: [.control, .option])
        Menu("Package…", systemImage: "shippingbox") {
            PackageMenuItems(organizer: organizer, onPackInOrder: openNamedPackage)
        }
        Button("Collect…", systemImage: "text.magnifyingglass") {
            openCollect()
        }
        .keyboardShortcut("u", modifiers: [.control, .option])

        Divider()

        Button("Open Inbox", systemImage: "tray.full") {
            openContainer()
        }
        SettingsToggles(organizer: organizer, launchAtLogin: launchAtLogin)

        Divider()

        Button("Quit") {
            NSApp.terminate(nil)
        }
    }

}

/// Inbox'ı dağıtmadan önce onay sorar. Menü çubuğu ve ⌃⌥L kısayolu kullanır.
func confirmAndDistribute(_ organizer: DownloadsOrganizer) {
    let confirmed = showAlert(
        String(localized: "Distribute all files in the Inbox?"),
        informativeText: String(localized: "Each file will be moved to its matching folder in Shelves (Shelf Images, Shelf Docs…)."),
        confirmTitle: String(localized: "Distribute")
    )
    if confirmed {
        organizer.distributeAll()
    }
}
