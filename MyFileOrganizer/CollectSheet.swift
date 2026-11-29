//
//  CollectSheet.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import SwiftUI

/// Adında belirli bir kelime geçen dosyaları bulup tek bir pakete toplar.
struct CollectSheet: View {
    let organizer: DownloadsOrganizer

    @Environment(\.dismiss) private var dismiss
    @State private var term = ""
    @State private var results: [SearchResult] = []
    /// Kullanıcının işaretini kaldırdığı dosyalar; geri kalan her şey varsayılan olarak seçilidir.
    @State private var excluded = Set<URL>()

    private var selectedFiles: [URL] {
        results.map(\.url).filter { !excluded.contains($0) }
    }

    private var trimmedTerm: String {
        term.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Dosya Topla")
                .font(.headline)
            Text("Adında yazdığın kelime geçen dosyalar İndirilenler ve Gelen klasörlerinde aranır, bulunanlar o adla yeni bir pakete toplanır.")
                .font(.callout)
                .foregroundStyle(.secondary)

            TextField("Kelime (ör. staj)", text: $term)
                .textFieldStyle(.roundedBorder)

            List(results) { result in
                Toggle(isOn: inclusionBinding(for: result)) {
                    HStack {
                        Text(result.name)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Text(result.location)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .overlay {
                if results.isEmpty && !trimmedTerm.isEmpty {
                    ContentUnavailableView.search(text: trimmedTerm)
                }
            }
            .frame(minHeight: 240)

            HStack {
                if !selectedFiles.isEmpty {
                    Text("\(selectedFiles.count) dosya → “\(trimmedTerm)” paketi")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Vazgeç", role: .cancel) {
                    dismiss()
                }
                Button("Paketle") {
                    organizer.packFiles(selectedFiles, named: trimmedTerm)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(selectedFiles.isEmpty)
            }
        }
        .padding()
        .frame(width: 520)
        .onChange(of: term) {
            // Sadece birkaç klasörün dosya adlarına bakıldığı için her harfte aramak ucuz.
            results = organizer.searchFiles(matching: term)
        }
    }

    private func inclusionBinding(for result: SearchResult) -> Binding<Bool> {
        Binding(
            get: { !excluded.contains(result.url) },
            set: { isIncluded in
                if isIncluded {
                    excluded.remove(result.url)
                } else {
                    excluded.insert(result.url)
                }
            }
        )
    }
}
