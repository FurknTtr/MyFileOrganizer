//
//  GlobalHotKeys.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 30.11.2026.
//

import Carbon.HIToolbox
import Foundation

/// Sistem genelinde çalışan ⌃⌥ kısayolları.
///
/// Klavye dinlenmez; tuşlar macOS'a kaydedilir ve basıldığında sistem haber verir.
/// Bu yüzden ek izin gerektirmez ve boştayken maliyeti yoktur.
final class GlobalHotKeys {
    enum Action: UInt32, CaseIterable {
        case newPackage = 1
        case addToLatestPackage
        case distribute
        case collect
        case packInOrder

        var keyCode: Int {
            switch self {
            case .newPackage: kVK_ANSI_P
            case .addToLatestPackage: kVK_ANSI_O
            // Türkçe Q klavyede bu tuş "ı" harfidir.
            case .packInOrder: kVK_ANSI_I
            case .distribute: kVK_ANSI_L
            case .collect: kVK_ANSI_U
            }
        }
    }

    /// Sadece Konteyner'da dosya varken anlamlı olan kısayollar.
    static let containerActions: [Action] = [.newPackage, .addToLatestPackage, .packInOrder, .distribute]

    /// Kısayolları diğer uygulamalarınkinden ayırmak için kullanılan imza ("MFOR").
    private static let signature: OSType = 0x4D46_4F52
    private static let modifiers = UInt32(controlKey | optionKey)

    var onAction: ((Action) -> Void)?

    private var registeredKeys: [Action: EventHotKeyRef] = [:]
    private var handler: EventHandlerRef?

    /// Verilen kısayolları açar ya da kapatır. Açarken başka bir uygulamanın kullandığı
    /// için kaydedilemeyen kısayolları döner.
    @discardableResult
    func setEnabled(_ enabled: Bool, for actions: [Action]) -> [Action] {
        installHandlerIfNeeded()
        var failed: [Action] = []

        for action in actions {
            if enabled {
                guard registeredKeys[action] == nil else { continue }
                var hotKey: EventHotKeyRef?
                let id = EventHotKeyID(signature: Self.signature, id: action.rawValue)
                let status = RegisterEventHotKey(
                    UInt32(action.keyCode), Self.modifiers, id, GetApplicationEventTarget(), 0, &hotKey
                )
                if status == noErr, let hotKey {
                    registeredKeys[action] = hotKey
                } else {
                    failed.append(action)
                }
            } else if let hotKey = registeredKeys.removeValue(forKey: action) {
                UnregisterEventHotKey(hotKey)
            }
        }
        return failed
    }

    private func installHandlerIfNeeded() {
        guard handler == nil else { return }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let userData = Unmanaged.passUnretained(self).toOpaque()

        InstallEventHandler(GetApplicationEventTarget(), { _, event, userData in
            guard let event, let userData else { return OSStatus(eventNotHandledErr) }

            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )
            guard status == noErr,
                  hotKeyID.signature == GlobalHotKeys.signature,
                  let action = Action(rawValue: hotKeyID.id)
            else { return OSStatus(eventNotHandledErr) }

            // Kısayol olayları ana iş parçacığında gelir.
            MainActor.assumeIsolated {
                Unmanaged<GlobalHotKeys>.fromOpaque(userData).takeUnretainedValue().onAction?(action)
            }
            return noErr
        }, 1, &eventType, userData, &handler)
    }
}
