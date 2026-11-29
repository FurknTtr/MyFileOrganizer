//
//  LaunchAtLogin.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import Foundation
import Observation
import ServiceManagement

/// Uygulamanın oturum açılışında otomatik başlamasını yönetir.
@Observable
final class LaunchAtLogin {
    private static let didConfigureKey = "didConfigureLaunchAtLogin"

    private(set) var isEnabled = SMAppService.mainApp.status == .enabled

    /// İlk çalıştırmada uygulamayı oturum açılışına ekler. Kullanıcı sonradan kapatırsa
    /// tekrar açılmaz.
    func enableOnFirstLaunch() throws {
        guard !UserDefaults.standard.bool(forKey: Self.didConfigureKey) else {
            refresh()
            return
        }
        UserDefaults.standard.set(true, forKey: Self.didConfigureKey)
        try setEnabled(true)
    }

    func setEnabled(_ enabled: Bool) throws {
        defer { refresh() }
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    func refresh() {
        isEnabled = SMAppService.mainApp.status == .enabled
    }
}
