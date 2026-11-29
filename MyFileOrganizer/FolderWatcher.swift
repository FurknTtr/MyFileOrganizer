//
//  FolderWatcher.swift
//  MyFileOrganizer
//
//  Created by Furkan Tatar on 29.11.2026.
//

import Foundation

/// Bir klasörün içeriği değiştiğinde (dosya eklenip/silindiğinde) haber verir.
final class FolderWatcher {
    private var source: DispatchSourceFileSystemObject?

    func start(watching url: URL, onChange: @escaping () -> Void) {
        stop()
        let descriptor = open(url.path(percentEncoded: false), O_EVTONLY)
        guard descriptor >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor,
            eventMask: .write,
            queue: .main
        )
        source.setEventHandler(handler: onChange)
        source.setCancelHandler { close(descriptor) }
        source.resume()
        self.source = source
    }

    func stop() {
        source?.cancel()
        source = nil
    }

    deinit {
        source?.cancel()
    }
}
