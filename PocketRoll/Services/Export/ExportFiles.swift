import Foundation

struct ExportFiles: Sendable {
    let root: URL

    func copy(_ source: URL, stock: FilmStock) throws -> PreparedExport {
        let id = UUID()
        let folder = root.appending(path: id.uuidString, directoryHint: .isDirectory)
        let destination = folder.appending(path: "POCKETROLL-\(stock.rawValue.uppercased()).jpg")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: source, to: destination)
            try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: destination.path)
            try Task.checkCancellation()
            return PreparedExport(id: id, url: destination, stock: stock)
        } catch {
            try? discard(id)
            throw error
        }
    }

    func discard(_ id: UUID) throws {
        // Only a generated identity is accepted; callers cannot ask to delete an arbitrary URL.
        let folder = root.appending(path: id.uuidString, directoryHint: .isDirectory)
        if FileManager.default.fileExists(atPath: folder.path) { try FileManager.default.removeItem(at: folder) }
    }

    func removeExpired(now: Date = Date()) throws {
        guard FileManager.default.fileExists(atPath: root.path) else { return }
        for folder in try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.creationDateKey, .isSymbolicLinkKey]) {
            guard let id = UUID(uuidString: folder.lastPathComponent) else { continue }
            let values = try folder.resourceValues(forKeys: [.creationDateKey, .isSymbolicLinkKey])
            // Run only at library startup. Interrupted system activities get a full day's grace.
            if values.isSymbolicLink != true, let date = values.creationDate, now.timeIntervalSince(date) > 86_400 {
                try discard(id)
            }
        }
    }
}
