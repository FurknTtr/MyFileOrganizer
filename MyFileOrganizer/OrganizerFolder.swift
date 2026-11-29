//
//  OrganizerFolder.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import Foundation
import UniformTypeIdentifiers

/// İndirilenler klasörü içinde uygulamanın yönettiği klasörler.
enum OrganizerFolder: String, CaseIterable, Identifiable {
    // Sistemdeki Belgeler, Müzik gibi klasörlerle karışmasın diye "Gelen" ön eki kullanılır.
    case images = "Gelen Görseller"
    case documents = "Gelen Belgeler"
    case videos = "Gelen Videolar"
    case music = "Gelen Müzik"
    case applications = "Gelen Uygulamalar"
    case archives = "Gelen Arşivler"
    case code = "Gelen Kod"
    case other = "Diğer"
    case container = "Konteyner"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .images: "photo"
        case .documents: "doc.text"
        case .videos: "film"
        case .music: "music.note"
        case .applications: "app.badge"
        case .archives: "archivebox"
        case .code: "chevron.left.forwardslash.chevron.right"
        case .other: "shippingbox"
        case .container: "tray.full"
        }
    }

    /// Word, Pages, OpenDocument gibi `.text` türüne uymayan belge türleri.
    private static let extraDocumentTypes: [UTType] = [
        "org.openxmlformats.wordprocessingml.document",
        "com.microsoft.word.doc",
        "org.oasis-open.opendocument.text",
        "com.apple.iwork.pages.sffpages",
        "com.apple.iwork.pages.pages"
    ].compactMap { UTType($0) } + [.pdf, .epub, .presentation, .spreadsheet]

    /// Uygulamalar ve kurulum dosyaları (.app, .dmg, .pkg).
    private static let applicationTypes: [UTType] = [
        "com.apple.installer-package-archive"
    ].compactMap { UTType($0) } + [.applicationBundle, .diskImage]

    /// Kaynak kod ve geliştirmede kullanılan veri dosyaları. Hepsi teknik olarak metin
    /// sayıldığı için Belgeler kontrolünden önce bakılır.
    private static let codeTypes: [UTType] = [.sourceCode, .script, .json, .commaSeparatedText, .xml, .yaml]

    /// Sistemde her zaman tanımlı olmayan arşiv türleri (ör. .rar, .7z) için uzantı yedeği.
    private static let archiveExtensions: Set<String> = ["zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz"]

    /// Dosyanın türüne göre hangi klasöre gitmesi gerektiğini tahmin eder.
    static func suggested(for url: URL) -> OrganizerFolder {
        let contentType = (try? url.resourceValues(forKeys: [.contentTypeKey]))?.contentType
            ?? UTType(filenameExtension: url.pathExtension)
        guard let type = contentType else {
            return archiveExtensions.contains(url.pathExtension.lowercased()) ? .archives : .other
        }

        if type.conforms(to: .image) { return .images }
        if type.conforms(to: .movie) { return .videos }
        if type.conforms(to: .audio) { return .music }
        // .dmg ve .pkg sistemde arşiv türünden de sayıldığı için arşivlerden önce bakılır.
        if applicationTypes.contains(where: { type.conforms(to: $0) }) { return .applications }
        if type.conforms(to: .archive) || archiveExtensions.contains(url.pathExtension.lowercased()) {
            return .archives
        }
        if codeTypes.contains(where: { type.conforms(to: $0) }) { return .code }
        if type.conforms(to: .text) || extraDocumentTypes.contains(where: { type.conforms(to: $0) }) {
            return .documents
        }
        return .other
    }
}
