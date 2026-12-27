#if DEBUG
import Foundation

/// Beispieldaten für Tests und Bildschirmfotos. Start mit dem Argument „-beispiel“, gespeichert wird dabei nichts.
enum Beispiel {
    static func daten(heute: Date = Date()) -> Daten {
        var d = Daten()
        d.gymHinzu("Gym 1"); d.gymHinzu("Gym 2")
        let zwei = d.gyms[1].id
        let k = Calendar.montags, a = Auswertung(trainings: [], plan: d.plan)
        let start: [String: Double] = ["schraeg": 50, "butterfly": 45, "latzug": 60, "rudern": 55, "reverse": 30, "seitheben": 8, "trizeps": 22.5, "bizeps": 12, "crunch": 30,
                                       "presse": 140, "strecker": 45, "beuger": 35, "rdl": 65, "waden": 50, "beinheben": 0]
        var zahl: [Trainingstag: Int] = [:]
        for w in -6...0 {
            for (i, tag) in [0, 1, 3, 4].enumerated() {
                let basis = k.date(byAdding: .day, value: tag, to: a.montag(heute, plus: w))!
                let beginn = k.date(bySettingHour: 17, minute: 32, second: 0, of: basis)!
                guard beginn < heute.addingTimeInterval(-7200) else { continue }
                let t: Trainingstag = i % 2 == 0 ? .ok : .uk, n = zahl[t, default: 0]
                zahl[t] = n + 1
                let anders = n % 5 == 3
                d.gym = anders ? zwei : ""
                d.beginnen(t, gefuehl: [3, 4, 2, 3, 4][n % 5], jetzt: beginn)
                for (j, u) in d.plan[t].enumerated() {
                    d.oeffnen(u.id, a)
                    let e = d.eintrag(u.id)!, stufe = Double((n + j % 3) / 4)
                    let f = anders && e.art == .geraet ? (u.id == "latzug" ? 0.5 : 0.8) : 1
                    let kilo = ((start[u.id]! + stufe * u.schritt) * f * 2).rounded() / 2
                    let wdh = u.min + (n + j % 3) % 4
                    d.aendern(e.id) { $0.saetze = [Satz(gewicht: kilo, wdh: wdh), Satz(gewicht: kilo, wdh: wdh - 1 + n % 2)] }
                    d.abhaken(e.id, satz: 0, jetzt: beginn.addingTimeInterval(Double(j) * 380 + 120))
                    d.abhaken(e.id, satz: 1, jetzt: beginn.addingTimeInterval(Double(j) * 380 + 330))
                }
                d.enden(jetzt: beginn.addingTimeInterval(3720 + Double(n % 3) * 240))
                if let id = d.abschliessen(gefuehl: [4, 4, 5, 3][n % 4]) { d.puls[id] = puls(beginn) }
            }
        }
        d.gym = ""
        return d
    }

    static func puls(_ beginn: Date) -> Pulsverlauf {
        let spitzen: [(Double, Double)] = [138, 146, 128, 131, 136, 141, 139, 158, 122, 126, 125, 129, 121, 124, 126, 130, 128, 133].enumerated()
            .map { ($1, 3.5 + Double($0 / 2) * 6.5 + ($0 % 2 == 1 ? 5 : 2)) }
        return Pulsverlauf(werte: (0...248).map { i in
            let t = Double(i) / 4, g = 92 + min(t, 12) * 1.6
            return Pulswert(zeit: beginn.addingTimeInterval(t * 60), puls: spitzen.map { g + ($0.0 - g) * exp(-pow((t - $0.1) / 0.9, 2)) }.reduce(g, max).rounded())
        })
    }
}
#endif
