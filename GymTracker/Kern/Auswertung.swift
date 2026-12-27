import Foundation

/// Rechnet aus allen Trainings Verlauf, Umrechnung zwischen Maschinen, Bestwerte und Serien.
/// Wird bei jeder Änderung neu angelegt und merkt sich Zwischenergebnisse.
final class Auswertung {
    /// älteste zuerst
    let trainings: [Training]
    let plan: Plan
    let kalender: Calendar
    private var faktorSpeicher: [String: [String: Faktor]] = [:]
    private var tageSpeicher: [String: [Trainingswert]] = [:]

    struct Faktor { var wert: Double; var messungen: Int; var haupt: Bool }
    /// Bester Satz eines Trainings, umgerechnet auf die Hauptmaschine
    struct Trainingswert { var training: UUID; var datum: Date; var eintrag: Eintrag; var satz: Satz; var maschine: String; var leistung: Double }

    init(trainings: [Training], plan: Plan, kalender: Calendar = .montags) {
        self.trainings = trainings.sorted { $0.start < $1.start }
        self.plan = plan
        self.kalender = kalender
    }

    // MARK: Leistung

    /// Gewicht × (1 + Wiederholungen ÷ 30). Ohne Gewicht zählen die Wiederholungen, immer unter jedem Satz mit Gewicht.
    static func leistung(_ s: Satz) -> Double {
        guard s.kilo > 0 else { return Double(s.wdh) / 1000 }
        return s.wdh > 1 ? s.kilo * (1 + Double(s.wdh) / 30) : s.kilo
    }
    /// Bei Übungen mit dem eigenen Körper zählt ein fester Grundwert mit (etwa das Gewicht der Beine).
    /// So passen „ohne Gewicht“ und „mit Zusatzgewicht“ auf dieselbe Kurve.
    static let koerperKilo = 30.0
    private func leistung(_ s: Satz, _ e: Eintrag) -> Double {
        art(e) == .koerper ? Self.leistung(Satz(gewicht: s.kilo + Self.koerperKilo, wdh: s.wdh)) : Self.leistung(s)
    }
    /// Nur Gleiches vergleichen: Sätze mit Gewicht nicht mit solchen, bei denen 0 kg eingetragen ist
    private static func gleichartig(_ a: Double, _ b: Double) -> Bool { (a < 0.1) == (b < 0.1) }
    static func bester(_ l: [Satz]) -> Satz? { l.max { leistung($0) < leistung($1) } }

    // MARK: Maschinen

    static func maschine(gym: String, nummer: Int, art: Uebungsart) -> String {
        art == .geraet || nummer > 1 ? gym + "#" + String(nummer) : "frei"
    }
    /// Die Art kommt aus dem aktuellen Plan, damit eine Änderung dort auch für alte Trainings gilt.
    func art(_ e: Eintrag) -> Uebungsart { plan.uebung(e.uebung)?.art(variante: e.variante) ?? e.art }
    func maschine(_ e: Eintrag) -> String { Self.maschine(gym: e.gym, nummer: e.maschine, art: art(e)) }

    /// Jede Maschine hat einen Faktor zur ersten je benutzten Maschine dieser Übung.
    /// Beim Wechsel gilt: gleiche Stärke wie zuletzt. Mehr dort ist danach echter Fortschritt.
    /// Bis zu drei Wechsel werden gemittelt. War man am selben Tag schon an einer anderen Maschine,
    /// zählt der Wert wegen der Ermüdung nur, solange es keinen besseren gibt.
    func faktoren(_ reihe: String) -> [String: Faktor] {
        if let f = faktorSpeicher[reihe] { return f }
        struct Messung { var maschine: String; var leistung: Double; var frisch: Bool }
        var liste: [Messung] = [], rang: [String] = []
        for t in trainings {
            var erste = true
            for e in t.eintraege where e.reihe == reihe {
                guard let b = Self.bester(e.fertige) else { continue }
                let m = maschine(e)
                if !rang.contains(m) { rang.append(m) }
                liste.append(Messung(maschine: m, leistung: b.kilo > 0 ? Self.leistung(b) : 0, frisch: erste))
                erste = false
            }
        }
        var f: [String: Faktor] = [:]
        for (r, m) in rang.enumerated() {
            if r == 0 { f[m] = Faktor(wert: 1, messungen: 3, haupt: true); continue }
            var werte: [(log: Double, frisch: Bool)] = []
            for (i, q) in liste.enumerated() where q.maschine == m && q.leistung > 0 {
                guard let p = liste[..<i].last(where: { $0.frisch }), p.maschine != m, p.leistung > 0,
                      let pr = rang.firstIndex(of: p.maschine), pr < r, let pf = f[p.maschine] else { continue }
                werte.append((log(q.leistung / (p.leistung / pf.wert)), q.frisch))
            }
            let frische = werte.filter(\.frisch)
            let gezaehlt = Array((frische.isEmpty ? werte : frische).prefix(3))
            let mittel = gezaehlt.isEmpty ? 0 : gezaehlt.reduce(0) { $0 + $1.log } / Double(gezaehlt.count)
            f[m] = Faktor(wert: exp(mittel), messungen: frische.isEmpty ? 0 : gezaehlt.count, haupt: false)
        }
        faktorSpeicher[reihe] = f
        return f
    }

    /// Leistung eines Satzes, umgerechnet auf die Hauptmaschine
    func vergleichbar(_ s: Satz, _ e: Eintrag) -> Double {
        guard s.kilo > 0 else { return leistung(s, e) }
        return leistung(s, e) / (faktoren(e.reihe)[maschine(e)]?.wert ?? 1)
    }

    // MARK: Verlauf

    /// Ein Wert pro Training, älteste zuerst
    func verlauf(_ reihe: String) -> [Trainingswert] {
        if let t = tageSpeicher[reihe] { return t }
        var l: [Trainingswert] = []
        for t in trainings {
            var top: Trainingswert?
            for e in t.eintraege where e.reihe == reihe {
                for s in e.fertige {
                    let w = vergleichbar(s, e)
                    if w > (top?.leistung ?? -1) {
                        top = Trainingswert(training: t.id, datum: t.start, eintrag: e, satz: s, maschine: maschine(e), leistung: w)
                    }
                }
            }
            if let top { l.append(top) }
        }
        tageSpeicher[reihe] = l
        return l
    }

    /// Bester Wert der letzten drei Trainings: Ein neues Gewicht mit weniger Wiederholungen sieht so nicht nach Rückschritt aus.
    static func geglaettet(_ w: [Double]) -> [Double] { w.indices.map { i in w[Swift.max(0, i - 2)...i].max()! } }
    func kurve(_ reihe: String) -> [Double] {
        let w = verlauf(reihe).map(\.leistung)
        return Self.geglaettet(w.filter { Self.gleichartig($0, w.last!) })
    }
    /// Steigerung seit dem ersten Training in Prozent
    func steigerung(_ reihe: String) -> Double? {
        let k = kurve(reihe)
        guard k.count > 1, let a = k.first, let b = k.last, a > 0 else { return nil }
        return (b / a - 1) * 100
    }

    /// Letzter Eintrag an genau dieser Maschine, für „Letztes Mal“
    func letzter(_ reihe: String, maschine m: String) -> Eintrag? {
        for t in trainings.reversed() {
            if let e = t.eintraege.last(where: { $0.reihe == reihe && !$0.fertige.isEmpty && maschine($0) == m }) { return e }
        }
        return nil
    }

    func maschinen(_ uebung: String, _ variante: String?, gym: String) -> [Int] {
        var n: Set<Int> = [1]
        for t in trainings { for e in t.eintraege where e.reihe == Reihe.schluessel(uebung, variante) && e.gym == gym { n.insert(e.maschine) } }
        return n.sorted()
    }

    /// Hat man sich woanders verbessert: Was heißt das ungefähr an dieser Maschine?
    func hinweis(_ reihe: String, maschine m: String, schritt: Double) -> Satz? {
        guard let neu = verlauf(reihe).last, neu.maschine != m, neu.satz.kilo > 0, schritt > 0,
              let f = faktoren(reihe)[m], let hier = letzter(reihe, maschine: m), let l = Self.bester(hier.fertige), l.kilo > 0 else { return nil }
        let gewicht = ((neu.leistung * f.wert / (l.wdh > 1 ? 1 + Double(l.wdh) / 30 : 1)) / schritt + 1e-6).rounded(.down) * schritt
        return gewicht > l.kilo ? Satz(gewicht: gewicht, wdh: l.wdh) : nil
    }

    struct Gleich: Identifiable { var id: String; var gewicht: Double; var messungen: Int }
    /// Welche Gewichte sich an den Maschinen gleich schwer anfühlen, gemessen am Bestwert
    func gleichSchwer(_ reihe: String) -> [Gleich] {
        let f = faktoren(reihe)
        guard f.count > 1, let b = verlauf(reihe).max(by: { $0.leistung < $1.leistung }), b.satz.kilo > 0, let bf = f[b.maschine] else { return [] }
        let haupt = b.satz.kilo / bf.wert
        return f.map { Gleich(id: $0.key, gewicht: (haupt * $0.value.wert * 2).rounded() / 2, messungen: $0.value.messungen) }
            .sorted { (f[$0.id]!.haupt ? 0 : 1, $0.id) < (f[$1.id]!.haupt ? 0 : 1, $1.id) }
    }

    // MARK: Bestwerte

    enum Bestwertart: String { case gewicht = "höchstes Gewicht", satz = "stärkster Satz", wdh = "meiste Wdh." }
    struct Bestwert: Identifiable {
        var id: String { training.uuidString + reihe }
        var training: UUID; var datum: Date; var reihe: String; var eintrag: Eintrag; var satz: Satz; var art: Bestwertart
    }

    private(set) lazy var bestwerte: [Bestwert] = {
        var alt: [String: [(satz: Satz, maschine: String, wert: Double)]] = [:], out: [Bestwert] = []
        for t in trainings {
            var neu: [String: [(satz: Satz, maschine: String, wert: Double)]] = [:], eintrag: [String: [Eintrag]] = [:]
            for e in t.eintraege {
                neu[e.reihe, default: []] += e.fertige.map { ($0, maschine(e), vergleichbar($0, e)) }
                eintrag[e.reihe, default: []].append(e)
            }
            for (r, l) in neu.sorted(by: { $0.key < $1.key }) {
                if let frueher = alt[r], !frueher.isEmpty, let fund = Self.bestwert(l, frueher) {
                    let e = eintrag[r]!.first { maschine($0) == fund.maschine } ?? eintrag[r]![0]
                    out.append(Bestwert(training: t.id, datum: t.start, reihe: r, eintrag: e, satz: fund.satz, art: fund.art))
                }
                alt[r, default: []] += l
            }
        }
        return out
    }()

    private static func bestwert(_ neu: [(satz: Satz, maschine: String, wert: Double)], _ alt: [(satz: Satz, maschine: String, wert: Double)])
        -> (satz: Satz, maschine: String, art: Bestwertart)? {
        /// Höchstes Gewicht zählt je Maschine, sonst wäre eine leichtgängige Maschine immer ein Rekord.
        let schwer = neu.filter { n in
            let hier = alt.filter { $0.maschine == n.maschine }
            return n.satz.kilo > 0 && !hier.isEmpty && n.satz.kilo > hier.map(\.satz.kilo).max()!
        }.max { $0.satz.kilo < $1.satz.kilo }
        if let s = schwer { return (s.satz, s.maschine, .gewicht) }
        if let top = neu.max(by: { $0.wert < $1.wert }), top.wert > alt.map(\.wert).max()! * (1 + 1e-9) { return (top.satz, top.maschine, top.satz.kilo > 0 ? .satz : .wdh) }
        for n in neu where n.satz.kilo > 0 {
            let gleich = alt.filter { $0.maschine == n.maschine && $0.satz.kilo == n.satz.kilo }
            if let m = gleich.map(\.satz.wdh).max(), n.satz.wdh > m { return (n.satz, n.maschine, .wdh) }
        }
        return nil
    }

    /// Ruhiger Tipp auf „Geschafft“: alle Sätze voll, beim nächsten Mal mehr Gewicht
    func tipps(_ t: Training) -> [(name: String, gewicht: Double, extra: Bool)] {
        t.eintraege.compactMap { e in
            guard let u = plan.uebung(e.uebung), e.fertige.count >= u.saetze, e.fertige.allSatisfy({ $0.wdh >= u.max }) else { return nil }
            let k = e.fertige.map(\.kilo)
            guard k.max() == k.min() || e.fertige.count > 1 else { return nil }
            return (e.name, k.max()! + u.schritt, u.art(variante: e.variante) == .koerper)
        }
    }

    // MARK: Wochen

    func montag(_ d: Date, plus wochen: Int = 0) -> Date {
        let m = kalender.dateInterval(of: .weekOfYear, for: d)!.start
        return kalender.date(byAdding: .weekOfYear, value: wochen, to: m)!
    }

    struct Woche {
        var von: Date, bis: Date
        var trainings: [Training]
        var bewegt: Double { trainings.reduce(0) { $0 + $1.bewegt } }
        var saetze: Int { trainings.reduce(0) { $0 + $1.satzzahl } }
        var minuten: Int { trainings.reduce(0) { $0 + $1.minuten } }
    }
    func woche(_ versatz: Int, heute: Date = Date()) -> Woche {
        let von = montag(heute, plus: versatz), bis = montag(heute, plus: versatz + 1)
        return Woche(von: von, bis: bis, trainings: trainings.filter { $0.start >= von && $0.start < bis })
    }

    func saetzeJeMuskel(_ w: Woche) -> [(muskel: String, saetze: Int)] {
        var z: [String: Int] = [:]
        for t in w.trainings { for e in t.eintraege {
            for m in plan.uebung(e.uebung)?.muskeln ?? Katalog.ok.first(where: { $0.id == e.uebung })?.muskeln ?? Katalog.uk.first(where: { $0.id == e.uebung })?.muskeln ?? [] { z[m, default: 0] += e.fertige.count }
        } }
        return Katalog.muskelgruppen.map { ($0, z[$0] ?? 0) }
    }

    /// Übungen, die in dieser Woche stärker waren als im letzten Training davor
    func staerker(_ w: Woche) -> [(name: String, text: String)] {
        var reihen: [String] = []
        for t in w.trainings { for e in t.eintraege where !reihen.contains(e.reihe) { reihen.append(e.reihe) } }
        return reihen.compactMap { r -> (String, String, Double)? in
            let v = verlauf(r)
            guard let neu = v.filter({ $0.datum >= w.von && $0.datum < w.bis }).max(by: { $0.leistung < $1.leistung }),
                  let alt = v.last(where: { $0.datum < w.von }), alt.leistung > 0, Self.gleichartig(alt.leistung, neu.leistung) else { return nil }
            let p = (neu.leistung / alt.leistung - 1) * 100
            guard p > 0.05 else { return nil }
            let gleicheMaschine = neu.maschine == alt.maschine, dw = neu.satz.kilo - alt.satz.kilo, dr = neu.satz.wdh - alt.satz.wdh
            let text = gleicheMaschine && dw > 0 ? "+" + Format.zahl(dw) + " kg" : gleicheMaschine && dw == 0 && dr > 0 ? "+\(dr) Wdh." : Format.prozent(p)
            return (neu.eintrag.name, text, p)
        }.sorted { $0.2 > $1.2 }.map { ($0.0, $0.1) }
    }

    // MARK: Serie und Abzeichen

    struct Serie { var jetzt: Int; var rekord: Int }
    /// Wochen am Stück mit erreichtem Wochenziel. Wochen mit Auszeit reißen die Serie nicht ab, zählen aber nur, wenn das Ziel erreicht ist.
    func serie(ziel: Int, auszeiten: [Auszeit], heute: Date = Date()) -> Serie {
        guard let erstes = trainings.first?.start else { return Serie(jetzt: 0, rekord: 0) }
        var zahl: [Date: Int] = [:]
        for t in trainings { zahl[montag(t.start), default: 0] += 1 }
        let aktuell = montag(heute)
        var w = montag(erstes), lauf = 0, rekord = 0
        while w <= aktuell {
            let naechste = montag(w, plus: 1)
            if (zahl[w] ?? 0) >= ziel { lauf += 1 }
            else if w < aktuell && !auszeiten.contains(where: { $0.von < naechste && $0.bis >= w }) { lauf = 0 }
            rekord = Swift.max(rekord, lauf)
            w = naechste
        }
        return Serie(jetzt: lauf, rekord: rekord)
    }

    struct Abzeichen: Identifiable { var id: String { text + wert }; var wert: String; var text: String; var erreicht: Bool }
    /// Je Kategorie das höchste erreichte und das nächste Abzeichen
    func abzeichen(serie: Serie) -> [Abzeichen] {
        let gewicht = trainings.reduce(0) { $0 + $1.bewegt } / 1000
        let arten: [(text: String, stand: Double, stufen: [Double], einheit: String)] = [
            ("bewegt", gewicht, [1, 10, 25, 50, 100, 250, 500, 1000], " t"),
            ("Bestwerte", Double(bestwerte.count), [1, 10, 25, 50, 100, 250, 500], ""),
            ("am Stück", Double(serie.rekord), [1, 4, 8, 12, 26, 52, 104], " W")]
        let paare = arten.map { a -> (Abzeichen, Abzeichen) in
            let i = Swift.min(a.stufen.lastIndex { a.stand >= $0 } ?? 0, a.stufen.count - 2)
            func eins(_ j: Int) -> Abzeichen { Abzeichen(wert: Format.zahl(a.stufen[j]) + a.einheit, text: a.text, erreicht: a.stand >= a.stufen[j]) }
            return (eins(i), eins(i + 1))
        }
        return paare.map(\.0) + paare.map(\.1)
    }

    // MARK: Zusammenhänge

    /// Mittlere Leistung eines Trainings im Vergleich zu den drei Trainings davor, in Prozent
    func tagesform(_ t: Training) -> Double? {
        var werte: [Double] = []
        for r in Set(t.eintraege.map(\.reihe)) {
            let v = verlauf(r)
            guard let i = v.firstIndex(where: { $0.training == t.id }), i > 0 else { continue }
            let davor = v[Swift.max(0, i - 3)..<i].map(\.leistung).filter { Self.gleichartig($0, v[i].leistung) }
            guard !davor.isEmpty else { continue }
            let schnitt = davor.reduce(0, +) / Double(davor.count)
            if schnitt > 0 { werte.append((v[i].leistung / schnitt - 1) * 100) }
        }
        return werte.isEmpty ? nil : werte.reduce(0, +) / Double(werte.count)
    }

    /// Unterschied der Tagesform zwischen zwei Gruppen. Erst ab je drei Trainings, sonst ist es Zufall.
    func unterschied(_ gruppe: (Training) -> Bool?) -> Double? {
        var ja: [Double] = [], nein: [Double] = []
        for t in trainings { if let g = gruppe(t), let f = tagesform(t) { if g { ja.append(f) } else { nein.append(f) } } }
        guard ja.count >= 3, nein.count >= 3 else { return nil }
        return ja.reduce(0, +) / Double(ja.count) - nein.reduce(0, +) / Double(nein.count)
    }
}

extension Calendar {
    static let montags: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "de_DE")
        c.firstWeekday = 2
        c.minimumDaysInFirstWeek = 4
        return c
    }()
}
