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
            Text("Collect Files")
                .font(.headline)
            Text("Files whose names contain this word are searched in Downloads, the Inbox and Shelves. Matches are packed into a new package with that name.")
                .font(.callout)
                .foregroundStyle(.secondary)

            TextField("Keyword (e.g. internship)", text: $term)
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
                    Text("^[\(selectedFiles.count) file](inflect: true) → “\(trimmedTerm)” package")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cancel", role: .cancel) {
                    dismiss()
                }
                Button("Pack") {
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
