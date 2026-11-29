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
            Text("Adlandırarak Paketle")
                .font(.headline)
            Text("Konteyner'daki dosyalar indirilme sırasına göre numaralanır ve bu adla bir pakete taşınır.")
                .font(.callout)
                .foregroundStyle(.secondary)

            TextField("Ad (ör. İşletim Sistemleri)", text: $name)
                .textFieldStyle(.roundedBorder)
                .onSubmit(pack)

            if let plan {
                Label(description(of: plan), systemImage: "plus")
                    .foregroundStyle(.secondary)
            }

            HStack {
                Spacer()
                Button("Vazgeç", role: .cancel) {
                    dismiss()
                }
                Button("Paketle", action: pack)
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
            return "“\(plan.name)” adında bir klasör zaten var. Yeni paket “\(plan.folderName)” olarak oluşturulacak: \(range)"
        }
        return "Yeni “\(plan.name)” paketi oluşturulacak: \(range)"
    }
}
