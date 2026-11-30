//
//  DownloadsOrganizer.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import AppKit
import Foundation
import Observation

/// Konteyner klasöründeki tek bir dosya.
struct ContainerItem: Identifiable {
    let url: URL
    let suggestedFolder: OrganizerFolder
    let icon: NSImage

    var id: URL { url }
    var name: String { url.lastPathComponent }
}

/// "Topla" aramasında bulunan bir dosya.
struct SearchResult: Identifiable {
    let url: URL
    /// Dosyanın bulunduğu klasörün adı (ör. "Gelen Belgeler").
    let location: String

    var id: URL { url }
    var name: String { url.lastPathComponent }
}

/// "Adlandırarak Paketle" yapılınca ne olacağının özeti.
struct NamedPackagePlan {
    /// Dosyalara verilecek ad ("Ad 1", "Ad 2"…).
    let name: String
    /// Oluşturulacak paket klasörünün adı; aynı adla bir klasör varsa "Ad (1)" olur.
    let folderName: String
    let fileCount: Int
}

/// Konteyner'ın içeriğinin topluca nereye paketleneceği.
enum PackageDestination {
    case new
    case existing(JobPackage)
}

/// İndirilenler klasörünü yönetir: klasörleri oluşturur, yeni inenleri Konteyner'a
/// toplar, Konteyner'ı topluca dağıtır veya bir pakete (ActiveJobN) taşır.
@Observable
final class DownloadsOrganizer {
    private static let autoCollectKey = "isAutoCollectEnabled"
    private static let lastArrivalKey = "lastArrivalDate"
    private static let lastPackageNumberKey = "lastPackageNumber"
    private static let packagePrefix = "ActiveJob"

    /// Konteyner'a son dosya düştükten sonra otomatik dağıtıma kadar beklenen süre.
    private static let autoDistributeDelay: TimeInterval = 30 * 60

    /// Tarayıcıların indirme sürerken kullandığı geçici uzantılar; bunlara dokunulmaz.
    private static let inProgressExtensions: Set<String> = [
        "crdownload", "download", "part", "partial", "opdownload", "tmp"
    ]

    private(set) var containerItems: [ContainerItem] = []
    /// Numaraya göre sıralı paketler; sonuncusu en son oluşturulandır.
    private(set) var packages: [JobPackage] = []
    /// Konteyner'ın otomatik dağıtılacağı zaman; Konteyner boşsa `nil`.
    private(set) var autoDistributeDate: Date?
    var lastError: String?

    /// Açıkken İndirilenler'e düşen her yeni dosya otomatik olarak Konteyner'a taşınır.
    var isAutoCollectEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isAutoCollectEnabled, forKey: Self.autoCollectKey)
            if isAutoCollectEnabled { sync() }
        }
    }

    var latestPackage: JobPackage? { packages.last }

    let downloadsURL: URL

    @ObservationIgnored private let fileManager = FileManager.default
    @ObservationIgnored private let downloadsWatcher = FolderWatcher()
    @ObservationIgnored private let containerWatcher = FolderWatcher()
    @ObservationIgnored private var pendingSync: Task<Void, Never>?
    @ObservationIgnored private var autoDistributeTask: Task<Void, Never>?

    /// Konteyner'a son dosyanın düştüğü an. Uygulama kapanıp açılsa da sayaç kaldığı yerden
    /// devam etsin diye diske yazılır.
    private var lastArrivalDate: Date? {
        get { UserDefaults.standard.object(forKey: Self.lastArrivalKey) as? Date }
        set { UserDefaults.standard.set(newValue, forKey: Self.lastArrivalKey) }
    }

    init() {
        // Sandbox içinde Downloads bir sembolik bağlantı olabilir; gerçek yolu kullan.
        downloadsURL = URL.downloadsDirectory.resolvingSymlinksInPath()
        isAutoCollectEnabled = UserDefaults.standard.object(forKey: Self.autoCollectKey) as? Bool ?? true
    }

    func url(for folder: OrganizerFolder) -> URL {
        downloadsURL.appending(path: folder.relativePath, directoryHint: .isDirectory)
    }

    func start() {
        createFolders()
        downloadsWatcher.start(watching: downloadsURL) { [weak self] in self?.scheduleSync() }
        containerWatcher.start(watching: url(for: .container)) { [weak self] in self?.scheduleSync() }
        sync()
    }

    /// Eksik olan yönetilen klasörleri oluşturur. Kullanıcı bir klasörü silmiş ya da
    /// yeniden adlandırmışsa asıl isimle yeniden oluşturulur.
    func createFolders() {
        for folder in OrganizerFolder.allCases {
            let folderURL = url(for: folder)
            guard !fileManager.fileExists(atPath: folderURL.path(percentEncoded: false)) else { continue }

            do {
                try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true)
            } catch {
                lastError = String(localized: "Couldn't create the “\(folder.relativePath)” folder: \(error.localizedDescription)")
                continue
            }

            // Eski Konteyner Çöp'e taşındıysa izleyici hâlâ onu izler; yeni klasörü izlemeye başla.
            if folder == .container {
                containerWatcher.start(watching: folderURL) { [weak self] in self?.scheduleSync() }
            }
        }
    }

    /// Eksik klasörleri tamamlar, yeni indirilenleri toplar, listeleri yeniler ve
    /// otomatik dağıtım sayacını ayarlar.
    func sync() {
        createFolders()
        if isAutoCollectEnabled { collectNewDownloads() }
        refreshContainer()
        refreshPackages()
        scheduleAutoDistribute()
    }

    /// İndirilenler kökündeki dosyaları Konteyner'a taşır. Kullanıcının klasörlerine dokunulmaz.
    func collectNewDownloads() {
        let managedNames: Set<String> = [OrganizerFolder.container.rawValue, OrganizerFolder.shelvesFolderName]
        let rootItems = contents(of: downloadsURL)
        let rootNames = Set(rootItems.map(\.lastPathComponent))
        var didCollect = false

        for item in rootItems {
            let name = item.lastPathComponent
            guard !managedNames.contains(name),
                  !isPlainFolder(item),
                  !Self.inProgressExtensions.contains(item.pathExtension.lowercased()),
                  // Firefox indirme sürerken asıl isimde boş bir dosya + ".part" dosyası tutar.
                  !rootNames.contains(name + ".part")
            else { continue }

            if move(item, into: url(for: .container)) { didCollect = true }
        }

        // Her yeni dosya otomatik dağıtım sayacını baştan başlatır.
        if didCollect { lastArrivalDate = .now }
    }

    /// Konteyner'daki her dosyayı türüne göre ilgili klasöre taşır.
    func distributeAll() {
        for item in containerItems {
            move(item.url, into: url(for: item.suggestedFolder))
        }
        sync()
    }

    /// Konteyner'ın tüm içeriğini yeni ya da var olan bir pakete taşır.
    func packAll(into destination: PackageDestination) {
        guard !containerItems.isEmpty else { return }

        let folderURL: URL
        switch destination {
        case .new:
            guard let created = createPackage() else { return }
            folderURL = created
        case .existing(let jobPackage):
            guard fileManager.fileExists(atPath: jobPackage.url.path(percentEncoded: false)) else {
                lastError = String(localized: "The “\(jobPackage.name)” package couldn't be found.")
                sync()
                return
            }
            folderURL = jobPackage.url
        }

        for item in containerItems {
            move(item.url, into: folderURL)
        }
        sync()
    }

    /// Adında verilen kelime geçen dosyaları arar. Sadece İndirilenler'in kökü ile
    /// uygulamanın kendi klasörlerine (Konteyner, Gelen…, Diğer) bakılır; paketler ve
    /// kullanıcının kendi klasörleri aranmaz. Büyük/küçük harf ve aksan fark etmez.
    func searchFiles(matching term: String) -> [SearchResult] {
        let term = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return [] }

        let locations = [(url: downloadsURL, name: String(localized: "Downloads"))]
            + OrganizerFolder.allCases.map { (url: url(for: $0), name: $0.relativePath) }

        return locations.flatMap { location in
            contents(of: location.url)
                .filter { file in
                    !isPlainFolder(file)
                        && !Self.inProgressExtensions.contains(file.pathExtension.lowercased())
                        && file.lastPathComponent.localizedStandardContains(term)
                }
                .map { SearchResult(url: $0, location: location.name) }
        }
    }

    /// Verilen dosyaları, verilen adla oluşturulan yeni bir pakete taşır.
    func packFiles(_ files: [URL], named name: String) {
        guard !files.isEmpty else { return }

        let folderName = sanitizedName(name)
        guard let folderURL = createPackage(named: folderName.isEmpty ? nil : folderName) else { return }

        for file in files {
            move(file, into: folderURL)
        }
        sync()
    }

    /// "Adlandırarak Paketle" yapılırsa ne olacağını hesaplar. Ad boşsa ya da
    /// Konteyner boşsa `nil` döner.
    func namedPackagePlan(for name: String) -> NamedPackagePlan? {
        let name = sanitizedName(name)
        guard !name.isEmpty, !containerItems.isEmpty else { return nil }

        return NamedPackagePlan(
            name: name,
            folderName: uniqueDestination(for: name, in: downloadsURL).lastPathComponent,
            fileCount: containerItems.count
        )
    }

    /// Konteyner'daki dosyaları indirilme sırasına göre "Ad 1", "Ad 2"… diye adlandırıp
    /// her seferinde yeni bir pakete taşır. Var olan paketlere asla eklenmez; aynı adla
    /// bir klasör varsa yeni paket "Ad (1)" olarak oluşturulur.
    func packAllInOrder(named name: String) {
        guard let plan = namedPackagePlan(for: name),
              let folderURL = createPackage(named: plan.name)
        else { return }

        // Tarayıcı dosyayı indirmeye başladığı anda oluşturur; bu yüzden oluşturulma
        // tarihi indirme sırasını verir. Taşıma ve yeniden adlandırma bu tarihi korur,
        // böylece eski dosyalar Konteyner'a geri konursa yine en başa sıralanır.
        let orderedItems = containerItems.sorted { creationDate(of: $0.url) < creationDate(of: $1.url) }
        for (offset, item) in orderedItems.enumerated() {
            let baseName = "\(plan.name) \(offset + 1)"
            let fileExtension = item.url.pathExtension
            move(item.url, into: folderURL, named: fileExtension.isEmpty ? baseName : "\(baseName).\(fileExtension)")
        }
        sync()
    }

    /// Paketin ilk seviyesinde dağıtılabilecek dosya sayısı (alt klasörler hariç).
    func distributableFileCount(in jobPackage: JobPackage) -> Int {
        contents(of: jobPackage.url).filter { !isPlainFolder($0) }.count
    }

    /// Paketin ilk seviyesindeki dosyaları türlerine göre dağıtır; alt klasörlere dokunulmaz.
    /// Paket tamamen boşalırsa klasörü Çöp'e taşınır.
    func distributePackage(_ jobPackage: JobPackage) {
        guard fileManager.fileExists(atPath: jobPackage.url.path(percentEncoded: false)) else {
            lastError = String(localized: "The “\(jobPackage.name)” package couldn't be found.")
            sync()
            return
        }

        for file in contents(of: jobPackage.url) where !isPlainFolder(file) {
            move(file, into: url(for: OrganizerFolder.suggested(for: file)))
        }

        if contents(of: jobPackage.url).isEmpty {
            do {
                try fileManager.trashItem(at: jobPackage.url, resultingItemURL: nil)
            } catch {
                lastError = String(localized: "Couldn't move “\(jobPackage.name)” to the Trash: \(error.localizedDescription)")
            }
        }
        sync()
    }

    // MARK: - Yardımcılar

    private func refreshContainer() {
        containerItems = contents(of: url(for: .container))
            .map { url in
                ContainerItem(
                    url: url,
                    suggestedFolder: OrganizerFolder.suggested(for: url),
                    icon: NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false))
                )
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// İndirilenler kökündeki paket olarak işaretlenmiş klasörleri bulur.
    private func refreshPackages() {
        packages = contents(of: downloadsURL)
            .compactMap { isPlainFolder($0) ? JobPackage(url: $0) : nil }
            .sorted { $0.number < $1.number }
    }

    /// Yeni bir paket klasörü oluşturup sıradaki numarayla işaretler. İsim verilmezse
    /// klasör ActiveJobN olarak adlandırılır.
    private func createPackage(named name: String? = nil) -> URL? {
        // Sayaç saklandığı için yeniden adlandırılan/silinen paketlerin numarası tekrar kullanılmaz.
        let storedNumber = UserDefaults.standard.integer(forKey: Self.lastPackageNumberKey)
        var number = max(storedNumber, packages.last?.number ?? 0) + 1
        var folderURL: URL

        if let name {
            folderURL = uniqueDestination(for: name, in: downloadsURL)
        } else {
            folderURL = packageURL(number: number)
            // Kullanıcı aynı isimde bir klasör oluşturmuş olabilir.
            while fileManager.fileExists(atPath: folderURL.path(percentEncoded: false)) {
                number += 1
                folderURL = packageURL(number: number)
            }
        }

        do {
            try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: false)
            try JobPackage.tag(folderURL, number: number)
            UserDefaults.standard.set(number, forKey: Self.lastPackageNumberKey)
            return folderURL
        } catch {
            lastError = String(localized: "Couldn't create the package: \(error.localizedDescription)")
            return nil
        }
    }

    private func packageURL(number: Int) -> URL {
        downloadsURL.appending(path: "\(Self.packagePrefix)\(number)", directoryHint: .isDirectory)
    }

    /// Konteyner doluysa son gelen dosyadan 30 dk sonra otomatik dağıtımı planlar.
    private func scheduleAutoDistribute() {
        guard !containerItems.isEmpty else {
            autoDistributeTask?.cancel()
            autoDistributeDate = nil
            lastArrivalDate = nil
            return
        }

        // Konteyner'a elle konmuş dosyalar varsa sayaç şimdi başlar.
        let arrival = lastArrivalDate ?? .now
        lastArrivalDate = arrival
        let fireDate = arrival.addingTimeInterval(Self.autoDistributeDelay)
        guard fireDate != autoDistributeDate else { return }

        autoDistributeDate = fireDate
        autoDistributeTask?.cancel()
        autoDistributeTask = Task {
            try? await Task.sleep(for: .seconds(max(0, fireDate.timeIntervalSinceNow)))
            guard !Task.isCancelled else { return }
            distributeAll()
        }
    }

    /// Klasör değişikliklerini kısa bir süre biriktirip tek seferde işler.
    private func scheduleSync() {
        pendingSync?.cancel()
        pendingSync = Task {
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            sync()
        }
    }

    /// Normal bir klasör mü? `.app` gibi paketler Finder'da dosya gibi göründüğü için klasör sayılmaz.
    private func isPlainFolder(_ url: URL) -> Bool {
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        return values?.isDirectory == true && values?.isPackage != true
    }

    private func contents(of directory: URL) -> [URL] {
        (try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentTypeKey, .isDirectoryKey, .isPackageKey],
            options: [.skipsHiddenFiles]
        )) ?? []
    }

    /// Klasör ve dosya adlarında kullanılamayan karakterleri temizler.
    private func sanitizedName(_ name: String) -> String {
        name
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacing("/", with: "-")
            .replacing(":", with: "-")
    }

    private func creationDate(of url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? .distantPast
    }

    /// Dosyayı klasöre taşır; `name` verilirse dosya bu adla taşınır.
    @discardableResult
    private func move(_ source: URL, into directory: URL, named name: String? = nil) -> Bool {
        let destination = uniqueDestination(for: name ?? source.lastPathComponent, in: directory)
        do {
            // Hedef klasör son senkronizasyondan beri silinmiş olabilir.
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            try fileManager.moveItem(at: source, to: destination)
            return true
        } catch {
            lastError = String(localized: "Couldn't move “\(source.lastPathComponent)”: \(error.localizedDescription)")
            return false
        }
    }

    /// Hedefte aynı isimde dosya varsa "dosya (1).pdf" gibi yeni bir isim üretir.
    private func uniqueDestination(for name: String, in directory: URL) -> URL {
        let baseName = (name as NSString).deletingPathExtension
        let fileExtension = (name as NSString).pathExtension
        var candidate = directory.appending(path: name)
        var counter = 1

        while fileManager.fileExists(atPath: candidate.path(percentEncoded: false)) {
            let newName = fileExtension.isEmpty
                ? "\(baseName) (\(counter))"
                : "\(baseName) (\(counter)).\(fileExtension)"
            candidate = directory.appending(path: newName)
            counter += 1
        }
        return candidate
    }
}
