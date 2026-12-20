import Foundation

struct LocalProgressStore {
    enum StoreError: Error { case unsupportedVersion, backupExclusionFailed }

    let directory: URL
    var file: URL { directory.appendingPathComponent("progress.json") }

    static func applicationStore() throws -> Self {
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
        #if DEBUG
        if let value = ProcessInfo.processInfo.environment["P01_TEST_STORE"], let id = UUID(uuidString: value) {
            return Self(directory: support.appendingPathComponent("UITests-\(id)", isDirectory: true))
        }
        #endif
        return Self(directory: support.appendingPathComponent("Rauchfrei", isDirectory: true))
    }

    func load() throws -> QuitProgress? {
        let data: Data
        do {
            data = try Data(contentsOf: file)
        } catch let error as NSError where error.domain == NSCocoaErrorDomain && error.code == NSFileReadNoSuchFileError {
            return nil
        }
        struct Header: Decodable { let version: Int }
        let decoder = JSONDecoder()
        guard try decoder.decode(Header.self, from: data).version == 1 else {
            throw StoreError.unsupportedVersion
        }
        let progress = try decoder.decode(QuitProgress.self, from: data)
        try excludeDirectoryFromBackup()
        return progress
    }

    func save(_ progress: QuitProgress) throws {
        let data = try JSONEncoder().encode(progress)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try excludeDirectoryFromBackup()
        #if os(iOS)
        try data.write(to: file, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: file, options: .atomic)
        #endif
    }

    func erase() throws {
        do {
            try FileManager.default.removeItem(at: file)
        } catch let error as NSError where error.domain == NSCocoaErrorDomain && error.code == NSFileNoSuchFileError {
            return
        }
    }

    private func excludeDirectoryFromBackup() throws {
        var folder = directory
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        folder.removeCachedResourceValue(forKey: .isExcludedFromBackupKey)
        guard try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true else {
            throw StoreError.backupExclusionFailed
        }
    }
}