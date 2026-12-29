import Foundation

/// Converts files written by version 1 of the app. That version used German keys, exercise ids and names.
/// Names the user changed are kept as they are.
enum LegacyFormat {
    static func upgrade(_ data: Data) throws -> Data {
        guard var root = convert(try JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return data }
        root["version"] = AppData.version
        return try JSONSerialization.data(withJSONObject: root)
    }

    private static func convert(_ value: Any) -> Any {
        if let list = value as? [Any] { return list.map(convert) }
        guard let old = value as? [String: Any] else { return value }
        /// Exercises, variants and entries all carry a kind. Gyms do not, so their names stay untouched.
        let isExercise = old["art"] != nil
        var out: [String: Any] = [:]
        for (key, v) in old {
            let new: Any
            switch key {
            case "maschinen": new = machineNames(v)
            case "notizen": new = v
            case "art", "tag", "grund", "pulsmesser": new = mapped(v) { values[$0] ?? $0 }
            case "uebung", "offeneUebung", "bild": new = mapped(v, exerciseID)
            case "id" where isExercise: new = mapped(v, exerciseID)
            case "name" where isExercise: new = mapped(v, name)
            case "variante": new = mapped(v, name)
            case "muskeln": new = (v as? [Any])?.map { mapped($0) { muscles[$0] ?? $0 } } ?? v
            default: new = convert(v)
            }
            out[keys[key] ?? key] = new
        }
        return out
    }

    private static func mapped(_ value: Any, _ change: (String) -> String) -> Any {
        if let s = value as? String { return change(s) }
        return value
    }
    private static func exerciseID(_ s: String) -> String { ids[s] ?? s }
    private static func name(_ s: String) -> String { names[s] ?? s }

    /// Keys look like "exercise|variant|gym#number".
    private static func machineNames(_ value: Any) -> Any {
        guard let old = value as? [String: String] else { return value }
        return Dictionary(old.map { key, title -> (String, String) in
            var parts = key.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            if parts.count > 2 { parts[0] = exerciseID(parts[0]); parts[1] = name(parts[1]) }
            return (parts.joined(separator: "|"), title)
        }, uniquingKeysWith: { first, _ in first })
    }

    private static let keys = [
        // Workouts
        "laufend": "activeWorkout", "offeneUebung": "openExerciseID", "trainings": "workouts", "maschinen": "machines", "auszeiten": "timesOff",
        "einstellungen": "settings", "puls": "heartRate", "habitsOffen": "pendingHabits", "tag": "day", "ende": "end", "letzterSatz": "lastSetAt",
        "gefuehlVorher": "moodBefore", "gefuehlNachher": "moodAfter", "eintraege": "entries",
        // Entries and sets
        "uebung": "exercise", "variante": "variant", "maschine": "machine", "art": "kind", "bauch": "isCore", "saetze": "sets", "aufwaermen": "warmups",
        "gewicht": "weight", "wdh": "reps", "fertig": "done",
        // Plan
        "ok": "upper", "uk": "lower", "bild": "image", "schritt": "step", "muskeln": "muscles", "varianten": "variants", "notizen": "notes",
        // Gyms, time off and heart rate
        "farbe": "color", "breite": "latitude", "laenge": "longitude", "von": "from", "bis": "until", "grund": "reason", "werte": "values", "zeit": "time",
        // Settings
        "intensitaet": "intensity", "gymErkennen": "detectGym", "wochenziel": "weeklyGoal", "pulsLesen": "readHeartRate", "ruheLesen": "readRecovery",
        "gewichtLesen": "readWeight", "trainingSpeichern": "saveWorkouts", "pulsmesser": "heartRateSensor", "letztesBackup": "lastBackup",
    ]
    private static let values = [
        "ok": "upper", "uk": "lower", "geraet": "machine", "frei": "freeWeight", "koerper": "bodyweight",
        "Urlaub": "Vacation", "Krankheit": "Illness", "Brustgurt": "Chest strap",
    ]
    private static let ids = [
        "schraeg": "incline", "latzug": "pulldown", "rudern": "row", "reverse": "reversefly", "seitheben": "lateral", "trizeps": "triceps", "bizeps": "biceps",
        "bank": "bench", "schulter": "shoulder", "presse": "legpress", "strecker": "legextension", "beuger": "legcurl", "waden": "calf", "beinheben": "legraise",
    ]
    private static let names = [
        "Schrägbank": "Incline press", "Butterfly": "Chest fly", "Latzug": "Lat pulldown", "Rudern": "Row", "Rudern am Kabel": "Cable row",
        "Rudern an der Maschine": "Machine row", "Rudern mit T-Bar": "T-bar row", "Rudern mit Langhantel": "Barbell row", "Butterfly reverse": "Reverse fly",
        "Seitheben": "Lateral raise", "Trizeps am Kabel": "Triceps pushdown", "Bizeps": "Biceps curl", "Bankdrücken": "Bench press",
        "Schulterdrücken": "Shoulder press", "Beinpresse": "Leg press", "Beinstrecker": "Leg extension", "Beinbeuger": "Leg curl",
        "Rumänisches Kreuzheben": "Romanian deadlift", "Wadenheben": "Calf raise", "Leg Raises": "Leg raises",
    ]
    private static let muscles = [
        "Brust": "Chest", "Rücken": "Back", "Schultern": "Shoulders", "Arme": "Arms", "Bauch": "Core", "Beine vorn": "Quads", "Beine hinten": "Hamstrings", "Waden": "Calves",
    ]
}
