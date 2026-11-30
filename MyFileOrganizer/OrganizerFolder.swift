//
//  OrganizerFolder.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import Foundation
import UniformTypeIdentifiers

/// İndirilenler klasörü içinde uygulamanın yönettiği klasörler.
///
/// Inbox İndirilenler'in kökünde, kategori klasörleri ise hepsi tek bir "Shelves"
/// klasörünün içinde durur; böylece uygulama kökte yalnızca iki klasör kaplar.
enum OrganizerFolder: String, CaseIterable, Identifiable {
    // Klasör adları arayüz dilinden bağımsız olarak sabittir; dil değişince uygulama
    // klasörlerini tanımaya devam etsin diye çevrilmezler. "Shelf" ön eki, klasörler
    // Shelves'in dışına taşınsa bile uygulamaya ait oldukları belli olsun diye kullanılır.
    case images = "Shelf Images"
    case documents = "Shelf Docs"
    case videos = "Shelf Videos"
    case music = "Shelf Audio"
    case applications = "Shelf Installers"
    case archives = "Shelf Archives"
    case code = "Shelf Code"
    case other = "Other"
    case container = "Inbox"

    /// Kategori klasörlerini barındıran klasörün adı.
    static let shelvesFolderName = "Shelves"

    var id: String { rawValue }

    /// İndirilenler'e göre göreli konumu (ör. "Shelves/Images").
    var relativePath: String {
        self == .container ? rawValue : "\(Self.shelvesFolderName)/\(rawValue)"
    }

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
