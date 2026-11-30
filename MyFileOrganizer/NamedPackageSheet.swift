//
//  NamedPackageSheet.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 30.11.2026.
//

import SwiftUI

/// Konteyner'daki dosyaları indirilme sırasına göre numaralayıp verilen adla paketler.
struct NamedPackageSheet: View {
    let organizer: DownloadsOrganizer

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    private var plan: NamedPackagePlan? {
        organizer.namedPackagePlan(for: name)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pack in Order")
                .font(.headline)
            Text("Files in the Inbox are numbered in download order and moved into a package with this name.")
                .font(.callout)
                .foregroundStyle(.secondary)

            TextField("Name (e.g. Operating Systems)", text: $name)
                .textFieldStyle(.roundedBorder)
                .onSubmit(pack)

            if let plan {
                Label(description(of: plan), systemImage: "plus")
                    .foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) {
                    dismiss()
                }
                Button("Pack", action: pack)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(plan == nil)
            }
        }
        .padding()
        .frame(width: 460)
    }

    private func pack() {
        guard plan != nil else { return }
        organizer.packAllInOrder(named: name)
        dismiss()
    }

    private func description(of plan: NamedPackagePlan) -> String {
        let range = plan.fileCount == 1
            ? "“\(plan.name) 1”"
            : "“\(plan.name) 1” – “\(plan.name) \(plan.fileCount)”"

        if plan.folderName != plan.name {
            return String(localized: "A folder named “\(plan.name)” already exists. The new package will be created as “\(plan.folderName)”: \(range)")
        }
        return String(localized: "A new “\(plan.name)” package will be created: \(range)")
    }
}
