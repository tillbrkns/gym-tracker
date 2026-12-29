import Foundation

/// Stores everything in one file on the iPhone. The same format is used for backups.
struct DataFile {
    let folder: URL
    var fileURL: URL { folder.appendingPathComponent("gym-tracker.json") }
    var previousURL: URL { folder.appendingPathComponent("gym-tracker-previous.json") }
    private var legacyURL: URL { folder.appendingPathComponent("gym-tracker-version-1.json") }
    /// Name of the previous copy in version 1
    private var oldPreviousURL: URL { folder.appendingPathComponent("gym-tracker-vorher.json") }

    static func encode(_ d: AppData) throws -> Data {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601WithMillis; e.outputFormatting = [.sortedKeys]
        return try e.encode(d)
    }
    enum ReadError: LocalizedError {
        case newerVersion
        var errorDescription: String? { "This file was created by a newer version of the app." }
    }
    private static func version(of data: Data) throws -> Int {
        struct Header: Decodable { var version: Int }
        return try JSONDecoder().decode(Header.self, from: data).version
    }
    static func read(_ data: Data) throws -> AppData {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601WithMillis
        let v = try version(of: data)
        guard v <= AppData.version else { throw ReadError.newerVersion }
        return try d.decode(AppData.self, from: v < 2 ? LegacyFormat.upgrade(data) : data)
    }

    func write(_ d: AppData) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Self.encode(d).write(to: fileURL, options: .atomic)
    }

    /// On launch: the file, otherwise the copy from the previous launch. An unreadable file is set aside, never overwritten.
    func load() -> AppData? {
        let fm = FileManager.default
        if let raw = try? Data(contentsOf: fileURL) {
            if let d = try? Self.read(raw) {
                try? raw.write(to: previousURL, options: .atomic)
                /// Keep the original once when upgrading from version 1.
                if (try? Self.version(of: raw)) == 1 { try? raw.write(to: legacyURL, options: .withoutOverwriting) }
                return d
            }
            try? fm.moveItem(at: fileURL, to: folder.appendingPathComponent("unreadable-\(Int(Date().timeIntervalSince1970)).json"))
        }
        return [previousURL, oldPreviousURL].lazy.compactMap { try? Self.read(Data(contentsOf: $0)) }.first
    }
}

private let isoFormat: ISO8601DateFormatter = {
    let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f
}()
extension JSONEncoder.DateEncodingStrategy {
    static let iso8601WithMillis = custom { d, e in var c = e.singleValueContainer(); try c.encode(isoFormat.string(from: d)) }
}
extension JSONDecoder.DateDecodingStrategy {
    static let iso8601WithMillis = custom { d in
        let c = try d.singleValueContainer(), s = try c.decode(String.self)
        guard let t = isoFormat.date(from: s) else { throw DecodingError.dataCorruptedError(in: c, debugDescription: s) }
        return t
    }
}
