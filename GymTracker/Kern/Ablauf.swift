import Foundation

/// Alles, was während eines Trainings mit den Daten passiert. Reine Logik, ohne Oberfläche, vollständig getestet.
extension Daten {
    static let hoechstensSaetze = 6
    static let hoechstensAufwaermen = 3
    static let hoechstensGyms = 3

    // MARK: Gyms

    var aktivesGym: Gym? { gyms.first { $0.id == gym } }
    var farbe: Int { aktivesGym?.farbe ?? einstellungen.farbe }

    /// Das erste Gym übernimmt alle bisherigen Trainings, auch ein laufendes.
    @discardableResult
    mutating func gymHinzu(_ name: String) -> Bool {
        guard gyms.count < Self.hoechstensGyms else { return false }
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = gyms.isEmpty ? "" : UUID().uuidString.prefix(8).lowercased()
        let farbe = gyms.isEmpty ? einstellungen.farbe : (0..<4).first { f in !gyms.contains { $0.farbe == f } } ?? 0
        gyms.append(Gym(id: String(id), name: n.isEmpty ? "Gym \(gyms.count + 1)" : String(n.prefix(16)), farbe: farbe))
        gymWaehlen(String(id))
        return true
    }

    /// Erledigte Sätze bleiben beim Gym, in dem sie gemacht wurden. Nur unberührte Übungen ziehen um.
    mutating func gymWaehlen(_ id: String) {
        guard gyms.contains(where: { $0.id == id }) else { return }
        gym = id
        guard var t = laufend else { return }
        t.eintraege.removeAll { $0.gym != id && $0.fertige.isEmpty && $0.aufwaermen.allSatisfy(\.leer) && $0.art == .geraet }
        if t.eintraege.allSatisfy({ $0.fertige.isEmpty }) { t.gym = id }
        laufend = t
    }

    mutating func gymEntfernen(_ id: String) {
        guard laufend == nil else { return }
        gyms.removeAll { $0.id == id }
        if !gyms.contains(where: { $0.id == gym }) { gym = gyms.first?.id ?? "" }
    }

    // MARK: Training

    mutating func beginnen(_ tag: Trainingstag, gefuehl: Int, jetzt: Date = Date()) {
        guard laufend == nil else { return }
        laufend = Training(tag: tag, gym: gym, start: jetzt, gefuehlVorher: gefuehl)
        offeneUebung = nil
    }

    /// Welche Übungen heute angezeigt werden: der Plan und alles, was schon angefangen wurde
    var heutige: [Uebung] {
        guard let t = laufend else { return [] }
        let p = plan[t.tag]
        var weitere: [Uebung] = []
        for e in t.eintraege where !e.fertige.isEmpty && !p.contains(where: { $0.id == e.uebung }) && !weitere.contains(where: { $0.id == e.uebung }) {
            weitere.append(plan.uebung(e.uebung) ?? (Katalog.ok + Katalog.uk).first { $0.id == e.uebung } ?? Uebung(id: e.uebung, name: e.name, bild: nil, art: e.art))
        }
        return p + weitere
    }

    func fertig(_ uebung: String) -> Bool {
        laufend?.eintraege.contains { $0.uebung == uebung && $0.allesFertig } ?? false
    }
    var fertigeUebungen: Int { heutige.filter { fertig($0.id) }.count }
    var hatSaetze: Bool { laufend?.eintraege.contains { !$0.fertige.isEmpty } ?? false }

    private func passt(_ e: Eintrag, _ u: Uebung) -> Bool {
        e.uebung == u.id && (e.gym == gym || u.art(variante: e.variante) != .geraet)
    }

    /// Eintrag, der gerade zu einer Übung gehört. Beim Gym-Wechsel zählt der im jetzigen Gym.
    func eintrag(_ uebung: String) -> Eintrag? {
        guard let u = heutige.first(where: { $0.id == uebung }), let l = laufend?.eintraege else { return nil }
        return l.last { passt($0, u) } ?? l.last { $0.uebung == uebung && $0.allesFertig }
    }

    mutating func oeffnen(_ uebung: String, _ a: Auswertung) {
        guard laufend != nil, let u = heutige.first(where: { $0.id == uebung }) else { return }
        offeneUebung = uebung
        if eintrag(uebung) == nil {
            let zuletzt = a.trainings.reversed().lazy.flatMap(\.eintraege).first { $0.uebung == uebung }?.variante
            let v = u.varianten.first { $0.name == zuletzt }?.name ?? u.varianten.first?.name
            laufend!.eintraege.append(neuerEintrag(u, variante: v, maschine: 1, a))
        }
    }

    func neuerEintrag(_ u: Uebung, variante: String?, maschine: Int, _ a: Auswertung) -> Eintrag {
        let art = u.art(variante: variante), reihe = Reihe.schluessel(u.id, variante)
        let alt = a.letzter(reihe, maschine: Auswertung.maschine(gym: gym, nummer: maschine, art: art))?.fertige ?? []
        /// Schon heute in einem anderen Gym gemachte Sätze zählen mit, damit niemand von vorn anfängt.
        let schon = laufend?.eintraege.filter { $0.uebung == u.id && $0.reihe == reihe && $0.gym != gym }.reduce(0) { $0 + $1.fertige.count } ?? 0
        let saetze = (0..<max(1, u.saetze - schon)).map { i -> Satz in
            guard let l = alt.isEmpty ? nil : alt[min(i, alt.count - 1)] else { return Satz(gewicht: art == .koerper ? 0 : nil, wdh: u.min) }
            return Satz(gewicht: l.gewicht, wdh: l.wdh)
        }
        return Eintrag(uebung: u.id, name: variante ?? u.name, variante: variante, gym: gym, maschine: maschine, art: art, bauch: u.bauch, saetze: saetze,
                       aufwaermen: Array(repeating: Aufwaermsatz(), count: min(Self.hoechstensAufwaermen, u.aufwaermen)))
    }

    mutating func aendern(_ id: UUID, _ f: (inout Eintrag) -> Void) {
        guard let i = laufend?.eintraege.firstIndex(where: { $0.id == id }) else { return }
        f(&laufend!.eintraege[i])
    }

    /// Hakt einen Satz ab. Falsch, wenn noch ein Gewicht fehlt.
    @discardableResult
    mutating func abhaken(_ id: UUID, satz i: Int, jetzt: Date = Date()) -> Bool {
        guard let e = laufend?.eintraege.first(where: { $0.id == id }), e.saetze.indices.contains(i), !e.saetze[i].fertig,
              e.saetze[i].gewicht != nil, e.art == .koerper || e.saetze[i].kilo > 0, e.saetze[i].wdh > 0 else { return false }
        aendern(id) { e in
            e.saetze[i].fertig = true
            for j in e.saetze.indices where j > i && !e.saetze[j].fertig && e.saetze[j].gewicht == nil { e.saetze[j].gewicht = e.saetze[i].gewicht }
        }
        laufend!.letzterSatz = jetzt
        return true
    }

    mutating func hakenWeg(_ id: UUID, satz i: Int) {
        aendern(id) { if $0.saetze.indices.contains(i) { $0.saetze[i].fertig = false } }
    }

    mutating func satzDazu(_ id: UUID, _ a: Auswertung) {
        aendern(id) { e in
            guard e.saetze.count < Self.hoechstensSaetze, let l = e.saetze.last else { return }
            let alt = a.letzter(e.reihe, maschine: a.maschine(e))?.fertige ?? []
            let n = e.saetze.count
            e.saetze.append(alt.indices.contains(n) ? Satz(gewicht: alt[n].gewicht, wdh: alt[n].wdh) : Satz(gewicht: l.gewicht, wdh: l.wdh))
        }
    }
    mutating func satzWeg(_ id: UUID, satz i: Int) {
        aendern(id) { if $0.saetze.count > 1, $0.saetze.indices.contains(i) { $0.saetze.remove(at: i) } }
    }

    /// Andere Maschine oder andere Variante. Schon erledigte Sätze bleiben bei ihrer Maschine.
    mutating func wechseln(_ uebung: String, variante: String?, maschine: Int, _ a: Auswertung) {
        guard let u = heutige.first(where: { $0.id == uebung }), let alt = eintrag(uebung) else { return }
        guard alt.variante != variante || alt.maschine != maschine else { return }
        if alt.fertige.isEmpty { laufend!.eintraege.removeAll { $0.id == alt.id } }
        let art = u.art(variante: variante)
        if let i = laufend!.eintraege.firstIndex(where: { $0.uebung == uebung && $0.variante == variante && $0.maschine == maschine && ($0.gym == gym || art != .geraet) }) {
            /// Der gewählte Eintrag kommt ans Ende, damit er der aktuelle ist.
            laufend!.eintraege.append(laufend!.eintraege.remove(at: i))
        } else {
            laufend!.eintraege.append(neuerEintrag(u, variante: variante, maschine: maschine, a))
        }
    }

    // MARK: Ende

    /// Ein Training gilt als vergessen, wenn seit vier Stunden nichts passiert ist.
    func vergessen(jetzt: Date = Date()) -> Bool {
        guard let t = laufend else { return false }
        return jetzt.timeIntervalSince(t.ende ?? t.letzterSatz ?? t.start) > 4 * 3600
    }

    /// Hält das Ende fest. Ohne einen einzigen Satz gibt es nichts zu beenden.
    @discardableResult
    mutating func enden(jetzt: Date = Date()) -> Bool {
        guard hatSaetze else { return false }
        laufend!.ende = jetzt
        return true
    }
    mutating func dochWeiter() { laufend?.ende = nil }

    mutating func abschliessen(gefuehl: Int, jetzt: Date = Date()) -> UUID? {
        guard hatSaetze, var t = laufend else { return nil }
        t.gefuehlNachher = gefuehl
        t.ende = t.ende ?? jetzt
        t.eintraege = t.eintraege.compactMap { e in
            var e = e
            e.saetze = e.fertige
            e.aufwaermen.removeAll(where: \.leer)
            return e.saetze.isEmpty ? nil : e
        }
        trainings.append(t)
        verwerfen()
        return t.id
    }

    mutating func verwerfen() { laufend = nil; offeneUebung = nil }

    /// Was als Nächstes dran ist: das laufende, sonst das andere als zuletzt
    var alsNaechstes: Trainingstag {
        if let t = laufend { return t.tag }
        return trainings.max { $0.start < $1.start }?.tag == .ok ? .uk : .ok
    }
}
