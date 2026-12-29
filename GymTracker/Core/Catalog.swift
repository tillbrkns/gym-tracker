import Foundation

/// All exercises that come with an image.
enum Catalog {
    static let startingPlan = Plan(
        upper: ["incline", "butterfly", "pulldown", "row", "reversefly", "lateral", "triceps", "biceps", "crunch"].map(exercise),
        lower: ["legpress", "legextension", "legcurl", "rdl", "calf", "legraise"].map(exercise))

    static func exercises(_ day: WorkoutDay) -> [Exercise] { day == .upper ? upper : lower }

    static let upper: [Exercise] = [
        Exercise(id: "incline", name: "Incline press", image: "incline", kind: .freeWeight, muscles: ["Chest"]),
        Exercise(id: "butterfly", name: "Chest fly", image: "butterfly", kind: .machine, muscles: ["Chest"]),
        Exercise(id: "pulldown", name: "Lat pulldown", image: "pulldown", kind: .machine, muscles: ["Back"]),
        Exercise(id: "row", name: "Row", image: "row", kind: .machine, muscles: ["Back"], variants: [
            Variant(name: "Cable row", kind: .machine), Variant(name: "Machine row", kind: .machine),
            Variant(name: "T-bar row", kind: .machine), Variant(name: "Barbell row", kind: .freeWeight)]),
        Exercise(id: "reversefly", name: "Reverse fly", image: "reversefly", kind: .machine, muscles: ["Shoulders"]),
        Exercise(id: "lateral", name: "Lateral raise", image: "lateral", kind: .freeWeight, step: 1, muscles: ["Shoulders"]),
        Exercise(id: "triceps", name: "Triceps pushdown", image: "triceps", kind: .machine, muscles: ["Arms"]),
        Exercise(id: "biceps", name: "Biceps curl", image: "biceps", kind: .freeWeight, step: 1, muscles: ["Arms"]),
        Exercise(id: "crunch", name: "Crunches", image: "crunch", kind: .machine, isCore: true, min: 15, max: 20, muscles: ["Core"]),
        Exercise(id: "bench", name: "Bench press", image: "bench", kind: .freeWeight, muscles: ["Chest"]),
        Exercise(id: "shoulder", name: "Shoulder press", image: "shoulder", kind: .machine, muscles: ["Shoulders"]),
    ]

    static let lower: [Exercise] = [
        Exercise(id: "legpress", name: "Leg press", image: "legpress", kind: .machine, muscles: ["Quads"]),
        Exercise(id: "legextension", name: "Leg extension", image: "legextension", kind: .machine, muscles: ["Quads"]),
        Exercise(id: "legcurl", name: "Leg curl", image: "legcurl", kind: .machine, muscles: ["Hamstrings"]),
        Exercise(id: "rdl", name: "Romanian deadlift", image: "rdl", kind: .freeWeight, muscles: ["Hamstrings"]),
        Exercise(id: "calf", name: "Calf raise", image: "calf", kind: .machine, muscles: ["Calves"]),
        Exercise(id: "legraise", name: "Leg raises", image: "legraise", kind: .bodyweight, isCore: true, min: 15, max: 20, muscles: ["Core"]),
    ]

    static func exercise(_ id: String) -> Exercise { (upper + lower).first { $0.id == id }! }
    static let muscleGroups = ["Back", "Chest", "Shoulders", "Arms", "Quads", "Hamstrings", "Calves", "Core"]

    static func customExercise(name: String) -> Exercise {
        Exercise(id: "custom-" + UUID().uuidString.prefix(8).lowercased(), name: name, image: nil, kind: .machine)
    }
}
