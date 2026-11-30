//
//  ContentView.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import AppKit
import SwiftUI

/// Inbox penceresinin dışarıdan (ör. ⌃⌥U, ⌃⌥I kısayolları) değiştirilebilen durumu.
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
                    "Inbox is empty",
                    systemImage: "tray",
                    description: Text("New downloads will appear here.")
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
        .navigationTitle("Inbox")
        .navigationSubtitle("^[\(organizer.containerItems.count) item](inflect: true)")
        .toolbar {
            ToolbarItem {
                Button("Collect…", systemImage: "text.magnifyingglass") {
                    windowState.activeSheet = .collect
                }
                .help("Collect files whose names contain a keyword into one package (⌃⌥U)")
            }
            ToolbarItem {
                Button("Show in Finder", systemImage: "folder") {
                    NSWorkspace.shared.open(organizer.downloadsURL)
                }
            }
            ToolbarItem {
                Menu("Settings", systemImage: "gearshape") {
                    SettingsToggles(organizer: organizer, launchAtLogin: launchAtLogin)
                    Divider()
                    Button("Quit MyFileOrganizer") {
                        NSApp.terminate(nil)
                    }
                }
            }
        }
        .confirmationDialog(
            "Distribute all files in the Inbox?",
            isPresented: $isConfirmingDistribute
        ) {
            Button("Distribute") {
                organizer.distributeAll()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Each file will be moved to its matching folder in Shelves (Shelf Images, Shelf Docs…).")
        }
        .alert(
            "Error",
            isPresented: Binding(
                get: { organizer.lastError != nil },
                set: { if !$0 { organizer.lastError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(organizer.lastError ?? "")
        }
        .frame(minWidth: 520, minHeight: 360)
    }

    private var actionBar: some View {
        HStack {
            if let date = organizer.autoDistributeDate {
                Label {
                    Text("Auto-distribute in \(date, style: .timer)")
                        .monospacedDigit()
                } icon: {
                    Image(systemName: "timer")
                }
                .foregroundStyle(.secondary)
            }

            Spacer()

            // Inbox boşken de paket dağıtılabilsin diye menü sadece hiçbir seçenek yokken kapanır.
            Menu("Package…", systemImage: "shippingbox") {
                PackageMenuItems(organizer: organizer) {
                    windowState.activeSheet = .namedPackage
                }
            }
            .fixedSize()
            .disabled(organizer.containerItems.isEmpty && organizer.packages.isEmpty)

            Button("Distribute", systemImage: "square.grid.2x2") {
                isConfirmingDistribute = true
            }
            .buttonStyle(.borderedProminent)
            .help("Shortcut: ⌃⌥L")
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
            // Klasör adları çevrilmediği için olduğu gibi gösterilir.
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
