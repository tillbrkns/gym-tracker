import Foundation

/// Speichert alles in einer Datei auf dem iPhone. Dieselbe Datei ist das Backup.
struct Sicherung {
    let ordner: URL
    var datei: URL { ordner.appendingPathComponent("gym-tracker.json") }
    var vorige: URL { ordner.appendingPathComponent("gym-tracker-vorher.json") }

    static func kodieren(_ d: Daten) throws -> Data {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601mitMilli; e.outputFormatting = [.sortedKeys]
        return try e.encode(d)
    }
    enum Fehler: LocalizedError {
        case neuer
        var errorDescription: String? { "Diese Datei stammt aus einer neueren Fassung der App." }
    }
    static func lesen(_ data: Data) throws -> Daten {
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601mitMilli
        struct Kopf: Decodable { var version: Int }
        guard try d.decode(Kopf.self, from: data).version <= Daten.version else { throw Fehler.neuer }
        return try d.decode(Daten.self, from: data)
    }

    func schreiben(_ d: Daten) throws {
        try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        try Self.kodieren(d).write(to: datei, options: .atomic)
    }

    /// Beim Start: die Datei, sonst die Fassung vom letzten Start. Eine unlesbare Datei wird beiseitegelegt, nie überschrieben.
    func laden() -> Daten? {
        let fm = FileManager.default
        if let roh = try? Data(contentsOf: datei) {
            if let d = try? Self.lesen(roh) {
                try? roh.write(to: vorige, options: .atomic)
                return d
            }
            try? fm.moveItem(at: datei, to: ordner.appendingPathComponent("unlesbar-\(Int(Date().timeIntervalSince1970)).json"))
        }
        return (try? Data(contentsOf: vorige)).flatMap { try? Self.lesen($0) }
    }
}

private let isoFormat: ISO8601DateFormatter = {
    let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f
}()
extension JSONEncoder.DateEncodingStrategy {
    static let iso8601mitMilli = custom { d, e in var c = e.singleValueContainer(); try c.encode(isoFormat.string(from: d)) }
}
extension JSONDecoder.DateDecodingStrategy {
    static let iso8601mitMilli = custom { d in
        let c = try d.singleValueContainer(), s = try c.decode(String.self)
        guard let t = isoFormat.date(from: s) else { throw DecodingError.dataCorruptedError(in: c, debugDescription: s) }
        return t
    }
}
