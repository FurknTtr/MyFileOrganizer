//
//  MyFileOrganizerApp.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import SwiftUI

@main
struct MyFileOrganizerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        let organizer = appDelegate.organizer

        // Simge sadece Konteyner'da bekleyen dosya varken menü çubuğunda görünür.
        MenuBarExtra(isInserted: .constant(!organizer.containerItems.isEmpty)) {
            MenuBarContent(
                organizer: organizer,
                launchAtLogin: appDelegate.launchAtLogin,
                openContainer: { appDelegate.showContainerWindow() },
                openCollect: { appDelegate.showCollectPanel() },
                openNamedPackage: { appDelegate.showNamedPackagePanel() }
            )
        } label: {
            Text("\(Image(systemName: "tray.full")) \(organizer.containerItems.count)")
        }
    }
}
