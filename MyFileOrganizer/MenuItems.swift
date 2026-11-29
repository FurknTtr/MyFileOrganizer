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
@discardableResult
func showAlert(_ message: String, informativeText: String, confirmTitle: String? = nil) -> Bool {
    NSApp.activate()
    let alert = NSAlert()
    alert.messageText = message
    alert.informativeText = informativeText
    if let confirmTitle {
        alert.addButton(withTitle: confirmTitle)
        alert.addButton(withTitle: "Vazgeç")
    } else {
        alert.addButton(withTitle: "Tamam")
    }
    return alert.runModal() == .alertFirstButtonReturn && confirmTitle != nil
}

/// Konteyner penceresi ve menü çubuğu tarafından paylaşılan paket seçenekleri.
struct PackageMenuItems: View {
    let organizer: DownloadsOrganizer
    /// Adlandırarak Paketle panelini açar.
    let onPackInOrder: () -> Void

    var body: some View {
        // Pakete ekleme seçenekleri Konteyner'da dosya varken anlamlı.
        Group {
            // Kısayollar menüde seçeneklerin yanında gösterilir; sistem genelinde
            // GlobalHotKeys tarafından da yakalanır.
            Button("Yeni Paket", systemImage: "plus") {
                organizer.packAll(into: .new)
            }
            .keyboardShortcut("p", modifiers: [.control, .option])
            Button("Adlandırarak Paketle…", systemImage: "list.number") {
                onPackInOrder()
            }
            .keyboardShortcut("i", modifiers: [.control, .option])
            if let latest = organizer.latestPackage {
                Button("Son Pakete Ekle (\(latest.name))", systemImage: "clock.arrow.circlepath") {
                    organizer.packAll(into: .existing(latest))
                }
                .keyboardShortcut("o", modifiers: [.control, .option])
                Menu("Pakete Ekle", systemImage: "folder") {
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
            Menu("Paketi Dağıt", systemImage: "square.grid.2x2") {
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
                "\(jobPackage.name) paketinde dağıtılacak dosya yok.",
                informativeText: "Paketteki alt klasörlere dokunulmaz."
            )
            return
        }

        let confirmed = showAlert(
            "\(jobPackage.name) paketindeki \(count) dosya dağıtılsın mı?",
            informativeText: "Dosyalar türlerine göre Gelen klasörlerine taşınacak. Alt klasörler pakette kalır; paket tamamen boşalırsa Çöp'e taşınır.",
            confirmTitle: "Dağıt"
        )
        if confirmed {
            organizer.distributePackage(jobPackage)
        }
    }
}

/// Konteyner penceresi ve menü çubuğu tarafından paylaşılan ayarlar.
struct SettingsToggles: View {
    @Bindable var organizer: DownloadsOrganizer
    let launchAtLogin: LaunchAtLogin

    var body: some View {
        Toggle("Yeni İndirilenleri Konteyner'a Topla", isOn: $organizer.isAutoCollectEnabled)
        Toggle(
            "Oturum Açınca Başlat",
            isOn: Binding(
                get: { launchAtLogin.isEnabled },
                set: { enabled in
                    do {
                        try launchAtLogin.setEnabled(enabled)
                    } catch {
                        organizer.lastError = "Oturum açılış ayarı değiştirilemedi: \(error.localizedDescription)"
                    }
                }
            )
        )
    }
}

/// Konteyner doluyken menü çubuğunda açılan menü.
struct MenuBarContent: View {
    let organizer: DownloadsOrganizer
    let launchAtLogin: LaunchAtLogin
    let openContainer: () -> Void
    let openCollect: () -> Void
    let openNamedPackage: () -> Void

    var body: some View {
        Text("Konteyner'da \(organizer.containerItems.count) dosya")
        if let date = organizer.autoDistributeDate {
            Text("Otomatik dağıtım: \(date.formatted(date: .omitted, time: .shortened))")
        }

        Divider()

        Button("Dağıt…", systemImage: "square.grid.2x2") {
            confirmAndDistribute(organizer)
        }
        .keyboardShortcut("l", modifiers: [.control, .option])
        Menu("Paket…", systemImage: "shippingbox") {
            PackageMenuItems(organizer: organizer, onPackInOrder: openNamedPackage)
        }
        Button("Topla…", systemImage: "text.magnifyingglass") {
            openCollect()
        }
        .keyboardShortcut("u", modifiers: [.control, .option])

        Divider()

        Button("Konteyner'ı Aç", systemImage: "tray.full") {
            openContainer()
        }
        SettingsToggles(organizer: organizer, launchAtLogin: launchAtLogin)

        Divider()

        Button("Çık") {
            NSApp.terminate(nil)
        }
    }

}

/// Konteyner'ı dağıtmadan önce onay sorar. Menü çubuğu ve ⌃⌥L kısayolu kullanır.
func confirmAndDistribute(_ organizer: DownloadsOrganizer) {
    let confirmed = showAlert(
        "Konteyner'daki tüm dosyaları dağıtmak istediğine emin misin?",
        informativeText: "Her dosya türüne göre ilgili klasöre (Gelen Görseller, Gelen Belgeler…) taşınacak.",
        confirmTitle: "Dağıt"
    )
    if confirmed {
        organizer.distributeAll()
    }
}
