//
//  ContentView.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import AppKit
import SwiftUI

/// Konteyner penceresinin dışarıdan (ör. ⌃⌥U, ⌃⌥I kısayolları) değiştirilebilen durumu.
@Observable
final class ContainerWindowState {
    enum Sheet: Identifiable {
        case collect
        case namedPackage

        var id: Self { self }
    }

    /// Pencerede açık olan panel; aynı anda yalnızca biri açık olabilir.
    var activeSheet: Sheet?
}

struct ContentView: View {
    @Bindable var organizer: DownloadsOrganizer
    let launchAtLogin: LaunchAtLogin
    @Bindable var windowState: ContainerWindowState
    @State private var isConfirmingDistribute = false

    var body: some View {
        List(organizer.containerItems) { item in
            ContainerRow(item: item)
        }
        .overlay {
            if organizer.containerItems.isEmpty {
                ContentUnavailableView(
                    "Konteyner boş",
                    systemImage: "tray",
                    description: Text("Yeni indirilen dosyalar burada görünecek.")
                )
            }
        }
        .safeAreaInset(edge: .bottom) {
            actionBar
        }
        .sheet(item: $windowState.activeSheet) { sheet in
            switch sheet {
            case .collect:
                CollectSheet(organizer: organizer)
            case .namedPackage:
                NamedPackageSheet(organizer: organizer)
            }
        }
        .navigationTitle("Konteyner")
        .navigationSubtitle("\(organizer.containerItems.count) öğe")
        .toolbar {
            ToolbarItem {
                Button("Topla…", systemImage: "text.magnifyingglass") {
                    windowState.activeSheet = .collect
                }
                .help("Adında belirli bir kelime geçen dosyaları tek bir pakete topla (⌃⌥U)")
            }
            ToolbarItem {
                Button("Finder'da Aç", systemImage: "folder") {
                    NSWorkspace.shared.open(organizer.downloadsURL)
                }
            }
            ToolbarItem {
                Menu("Ayarlar", systemImage: "gearshape") {
                    SettingsToggles(organizer: organizer, launchAtLogin: launchAtLogin)
                    Divider()
                    Button("Uygulamadan Çık") {
                        NSApp.terminate(nil)
                    }
                }
            }
        }
        .confirmationDialog(
            "Konteyner'daki tüm dosyaları dağıtmak istediğine emin misin?",
            isPresented: $isConfirmingDistribute
        ) {
            Button("Dağıt") {
                organizer.distributeAll()
            }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Her dosya türüne göre ilgili klasöre (Gelen Görseller, Gelen Belgeler…) taşınacak.")
        }
        .alert(
            "Hata",
            isPresented: Binding(
                get: { organizer.lastError != nil },
                set: { if !$0 { organizer.lastError = nil } }
            )
        ) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(organizer.lastError ?? "")
        }
        .frame(minWidth: 520, minHeight: 360)
    }

    private var actionBar: some View {
        HStack {
            if let date = organizer.autoDistributeDate {
                Label {
                    Text("Otomatik dağıtıma kalan: \(date, style: .timer)")
                        .monospacedDigit()
                } icon: {
                    Image(systemName: "timer")
                }
                .foregroundStyle(.secondary)
            }

            Spacer()

            // Konteyner boşken de paket dağıtılabilsin diye menü sadece hiçbir seçenek yokken kapanır.
            Menu("Paket…", systemImage: "shippingbox") {
                PackageMenuItems(organizer: organizer) {
                    windowState.activeSheet = .namedPackage
                }
            }
            .fixedSize()
            .disabled(organizer.containerItems.isEmpty && organizer.packages.isEmpty)

            Button("Dağıt", systemImage: "square.grid.2x2") {
                isConfirmingDistribute = true
            }
            .buttonStyle(.borderedProminent)
            .help("Kısayol: ⌃⌥L")
            .disabled(organizer.containerItems.isEmpty)
        }
        .padding()
        .background(.bar)
    }
}

private struct ContainerRow: View {
    let item: ContainerItem

    var body: some View {
        HStack {
            Image(nsImage: item.icon)
                .resizable()
                .frame(width: 24, height: 24)
            Text(item.name)
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
            Label(item.suggestedFolder.rawValue, systemImage: item.suggestedFolder.systemImage)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    ContentView(organizer: DownloadsOrganizer(), launchAtLogin: LaunchAtLogin(), windowState: ContainerWindowState())
}
