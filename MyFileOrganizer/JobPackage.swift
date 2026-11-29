//
//  JobPackage.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import Foundation

/// İndirilenler içindeki bir paket (ActiveJobN) klasörü.
///
/// Klasör adına göre değil, üzerine yazılan bir extended attribute'a göre tanınır;
/// böylece kullanıcı klasörü yeniden adlandırsa da paket bulunmaya devam eder.
struct JobPackage: Identifiable {
    private static let attributeName = "com.furkn.MyFileOrganizer.package"

    let url: URL
    let number: Int

    var id: URL { url }
    var name: String { url.lastPathComponent }

    /// Klasör bir paket değilse `nil` döner.
    init?(url: URL) {
        guard let number = Self.readTag(at: url) else { return nil }
        self.url = url
        self.number = number
    }

    /// Klasörü verilen numarayla paket olarak işaretler.
    static func tag(_ url: URL, number: Int) throws {
        let value = Array(String(number).utf8)
        let result = setxattr(url.path(percentEncoded: false), attributeName, value, value.count, 0, 0)
        guard result == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
    }

    private static func readTag(at url: URL) -> Int? {
        let path = url.path(percentEncoded: false)
        let size = getxattr(path, attributeName, nil, 0, 0, 0)
        guard size > 0 else { return nil }

        var buffer = [UInt8](repeating: 0, count: size)
        guard getxattr(path, attributeName, &buffer, size, 0, 0) == size else { return nil }
        return Int(String(decoding: buffer, as: UTF8.self))
    }
}
