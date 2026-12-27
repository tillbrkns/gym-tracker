import XCTest
@testable import GymTracker

final class KernTests: XCTestCase {
    let t0 = Date(timeIntervalSince1970: 1_797_000_000) // Freitag, 11. Dezember 2026

    func training(_ tag: Double, _ gym: String, _ l: [(String, Int, Double, Int)]) -> Training {
        Training(tag: .ok, gym: gym, start: t0.addingTimeInterval(tag * 86400), ende: t0.addingTimeInterval(tag * 86400 + 3600), eintraege: l.map { u, m, kg, w in
            Eintrag(uebung: u, name: u, gym: gym, maschine: m, art: Katalog.uebung(u).art, saetze: [Satz(gewicht: kg, wdh: w, fertig: true)])
        })
    }
    func leer(_ d: Daten) -> Auswertung { Auswertung(trainings: d.trainings, plan: d.plan) }

    // MARK: Umrechnung

    func testTillsLatzugBeispiel() {
        let a = Auswertung(trainings: [training(0, "", [("latzug", 1, 70, 10)]), training(2, "b", [("latzug", 1, 35, 10)]), training(4, "b", [("latzug", 1, 37.5, 10)])], plan: Katalog.startplan)
        XCTAssertEqual(a.faktoren("latzug|")["b#1"]!.wert, 0.5, accuracy: 1e-9)
        XCTAssertEqual(a.steigerung("latzug|")!, 7.142857, accuracy: 1e-4)
        XCTAssertEqual(a.hinweis("latzug|", maschine: "#1", schritt: 2.5), Satz(gewicht: 75, wdh: 10))
        XCTAssertEqual(a.gleichSchwer("latzug|").map(\.gewicht), [75, 37.5])
    }
    func testMuederWechselZaehltNurBisEsBesseresGibt() {
        let a1 = Auswertung(trainings: [training(0, "", [("latzug", 1, 70, 10), ("latzug", 2, 40, 8)])], plan: Katalog.startplan)
        XCTAssertEqual(a1.faktoren("latzug|")["#2"]!.messungen, 0)
        let a2 = Auswertung(trainings: a1.trainings + [training(2, "", [("latzug", 2, 40, 10)])], plan: Katalog.startplan)
        XCTAssertEqual(a2.faktoren("latzug|")["#2"]!.wert, 40.0 / 70, accuracy: 1e-9)
    }
    func testFreieGewichteGeltenUeberall() {
        let a = Auswertung(trainings: [training(0, "", [("bizeps", 1, 12, 10)]), training(2, "b", [("bizeps", 1, 14, 10)])], plan: Katalog.startplan)
        XCTAssertEqual(a.faktoren("bizeps|").count, 1)
        XCTAssertEqual(a.letzter("bizeps|", maschine: "frei")!.saetze[0].gewicht, 14)
    }
    func testLeistung() {
        XCTAssertEqual(Auswertung.leistung(Satz(gewicht: 50, wdh: 11)), 68.33, accuracy: 0.01)
        XCTAssertEqual(Auswertung.leistung(Satz(gewicht: 55, wdh: 8)), 69.67, accuracy: 0.01)
    }

    // MARK: Fehler aus dem Testbericht

    func testGymWechselMittenImTrainingBehaeltSaetze() {
        var d = Daten(); d.beginnen(.ok, gefuehl: 3, jetzt: t0)
        d.oeffnen("latzug", leer(d)); var e = d.eintrag("latzug")!
        d.aendern(e.id) { $0.saetze = [Satz(gewicht: 70, wdh: 10), Satz(gewicht: 75, wdh: 7)] }
        d.abhaken(e.id, satz: 0); d.abhaken(e.id, satz: 1)
        XCTAssertTrue(d.fertig("latzug"))
        d.gymHinzu("McFit"); XCTAssertTrue(d.fertig("latzug")) // erstes Gym übernimmt alles
        XCTAssertEqual(d.aktivesGym?.name, "McFit")
        d.oeffnen("butterfly", leer(d)); e = d.eintrag("butterfly")!
        d.aendern(e.id) { $0.saetze[0].gewicht = 50 }; d.abhaken(e.id, satz: 0)
        d.gymHinzu("Uni")
        XCTAssertTrue(d.fertig("latzug")); XCTAssertFalse(d.fertig("butterfly"))
        d.oeffnen("butterfly", leer(d)); let neu = d.eintrag("butterfly")!
        XCTAssertNotEqual(neu.id, e.id); XCTAssertEqual(neu.saetze.count, 1); XCTAssertNil(neu.saetze[0].gewicht)
        d.aendern(neu.id) { $0.saetze[0].gewicht = 40 }; d.abhaken(neu.id, satz: 0)
        XCTAssertTrue(d.fertig("butterfly"))
        d.oeffnen("latzug", leer(d)); XCTAssertEqual(d.eintrag("latzug")?.gym, "")
        d.enden(jetzt: t0.addingTimeInterval(3600)); XCTAssertNotNil(d.abschliessen(gefuehl: 4))
        XCTAssertEqual(d.trainings[0].bewegt, 1945)
        XCTAssertEqual(Set(d.trainings[0].eintraege.map(\.gym)).count, 2)
    }
    func testVergessenesTraining() {
        var d = Daten(); d.beginnen(.ok, gefuehl: 3, jetzt: t0); d.oeffnen("bizeps", leer(d)); let e = d.eintrag("bizeps")!
        d.aendern(e.id) { $0.saetze[0].gewicht = 12 }
        d.abhaken(e.id, satz: 0, jetzt: t0.addingTimeInterval(1800))
        XCTAssertFalse(d.vergessen(jetzt: t0.addingTimeInterval(7200)))
        XCTAssertTrue(d.vergessen(jetzt: t0.addingTimeInterval(86400)))
        d.enden(jetzt: d.laufend!.letzterSatz!); _ = d.abschliessen(gefuehl: 3, jetzt: t0.addingTimeInterval(86400))
        XCTAssertEqual(d.trainings[0].minuten, 30)
    }
    func testDoppeltippUndHakenWeg() {
        var d = Daten(); d.beginnen(.ok, gefuehl: 3); d.oeffnen("bizeps", leer(d)); let e = d.eintrag("bizeps")!
        XCTAssertFalse(d.abhaken(e.id, satz: 0)) // Gewicht fehlt
        d.aendern(e.id) { $0.saetze[0].gewicht = 12 }
        XCTAssertTrue(d.abhaken(e.id, satz: 0)); XCTAssertFalse(d.abhaken(e.id, satz: 0))
        XCTAssertEqual(d.eintrag("bizeps")!.fertige.count, 1); XCTAssertEqual(d.eintrag("bizeps")!.saetze[1].gewicht, 12)
        d.hakenWeg(e.id, satz: 0); XCTAssertEqual(d.eintrag("bizeps")!.fertige.count, 0)
    }
    func testLeeresTrainingEndetNicht() {
        var d = Daten(); d.beginnen(.uk, gefuehl: 3)
        XCTAssertFalse(d.enden()); XCTAssertNil(d.abschliessen(gefuehl: 3)); XCTAssertNotNil(d.laufend)
    }

    // MARK: Ablauf

    func testLetztesMalJeSatz() {
        var d = Daten()
        d.trainings = [Training(tag: .ok, gym: "", start: t0, eintraege: [Eintrag(uebung: "latzug", name: "Latzug", gym: "", art: .geraet, saetze: [Satz(gewicht: 70, wdh: 10, fertig: true), Satz(gewicht: 75, wdh: 7, fertig: true), Satz(gewicht: 60, wdh: 12, fertig: true)])])]
        let a = leer(d); d.beginnen(.ok, gefuehl: 3); d.oeffnen("latzug", a)
        let e = d.eintrag("latzug")!
        XCTAssertEqual(e.saetze, [Satz(gewicht: 70, wdh: 10), Satz(gewicht: 75, wdh: 7)])
        d.satzDazu(e.id, a); XCTAssertEqual(d.eintrag("latzug")!.saetze[2], Satz(gewicht: 60, wdh: 12))
        for _ in 0..<9 { d.satzDazu(e.id, a) }; XCTAssertEqual(d.eintrag("latzug")!.saetze.count, 6)
    }
    func testAndereMaschineUndVarianten() {
        var d = Daten(); d.beginnen(.ok, gefuehl: 3); let a = leer(d)
        d.oeffnen("rudern", a); XCTAssertEqual(d.eintrag("rudern")!.name, "Rudern am Kabel")
        let e = d.eintrag("rudern")!; d.aendern(e.id) { $0.saetze[0].gewicht = 60 }; d.abhaken(e.id, satz: 0)
        d.wechseln("rudern", variante: "Rudern mit Langhantel", maschine: 1, a)
        XCTAssertEqual(d.eintrag("rudern")!.art, .frei); XCTAssertEqual(d.laufend!.eintraege.count, 2)
        d.wechseln("rudern", variante: "Rudern am Kabel", maschine: 1, a)
        XCTAssertEqual(d.eintrag("rudern")!.id, e.id); XCTAssertEqual(d.laufend!.eintraege.count, 1)
        d.wechseln("rudern", variante: "Rudern am Kabel", maschine: 2, a)
        XCTAssertNil(d.eintrag("rudern")!.saetze[0].gewicht)
    }

    // MARK: Auswertung

    func testBestwerte() {
        let a = Auswertung(trainings: [training(0, "", [("latzug", 1, 70, 10)]), training(2, "", [("latzug", 1, 72.5, 8)]), training(4, "", [("latzug", 1, 70, 12)]), training(6, "", [("latzug", 1, 60, 5)])], plan: Katalog.startplan)
        XCTAssertEqual(a.bestwerte.map(\.art), [.gewicht, .satz])
    }
    func testSerieMitAuszeit() {
        let m = Auswertung(trainings: [], plan: Katalog.startplan).montag(t0)
        func t(_ w: Int, _ d: Int) -> Training { Training(tag: .ok, gym: "", start: m.addingTimeInterval(Double(w * 7 + d) * 86400 + 60000)) }
        let l = [t(0, 0), t(0, 2), t(1, 0), t(1, 2), t(3, 0), t(3, 1)], a = Auswertung(trainings: l, plan: Katalog.startplan)
        let heute = m.addingTimeInterval(4 * 7 * 86400 + 3600)
        XCTAssertEqual(a.serie(ziel: 2, auszeiten: [], heute: heute).jetzt, 1)
        XCTAssertEqual(a.serie(ziel: 2, auszeiten: [], heute: heute).rekord, 2)
        let pause = Auszeit(von: m.addingTimeInterval(14 * 86400), bis: m.addingTimeInterval(20 * 86400), grund: .urlaub)
        XCTAssertEqual(a.serie(ziel: 2, auszeiten: [pause], heute: heute).jetzt, 3)
    }
    /// Leg Raises erst ohne, dann mit Zusatzgewicht: Prozente müssen vernünftig bleiben.
    func testOhneUndMitGewicht() {
        let a = Auswertung(trainings: [training(0, "", [("beinheben", 1, 0, 15)]), training(7, "", [("beinheben", 1, 0, 18)]), training(14, "", [("beinheben", 1, 2.5, 18)])], plan: Katalog.startplan)
        XCTAssertEqual(a.steigerung("beinheben|")!, 15.6, accuracy: 0.1)
        XCTAssertEqual(a.tagesform(a.trainings[2])!, 11.83, accuracy: 0.05)
        let b = Auswertung(trainings: [training(0, "", [("latzug", 1, 0, 10)]), training(7, "", [("latzug", 1, 50, 10)])], plan: Katalog.startplan)
        XCTAssertNil(b.steigerung("latzug|")); XCTAssertNil(b.tagesform(b.trainings[1]))
        let d = Beispiel.daten(heute: t0.addingTimeInterval(86400 * 50)), c = Auswertung(trainings: d.trainings, plan: d.plan)
        for u in d.plan.alle { if let p = c.steigerung(Reihe.schluessel(u.id, u.varianten.first?.name)) { XCTAssertLessThan(abs(p), 60, u.id) } }
        for t in c.trainings { if let f = c.tagesform(t) { XCTAssertLessThan(abs(f), 30) } }
    }
    func testTipp() {
        var t = training(0, "", [("butterfly", 1, 55, 12)]); t.eintraege[0].saetze.append(Satz(gewicht: 55, wdh: 12, fertig: true))
        let a = Auswertung(trainings: [t], plan: Katalog.startplan)
        XCTAssertEqual(a.tipps(t).map(\.gewicht), [57.5])
        t.eintraege[0].saetze[1].wdh = 11; XCTAssertTrue(a.tipps(t).isEmpty)
    }
    func testPuls() {
        let p = Beispiel.puls(t0)
        XCTAssertEqual(p.hoechster?.puls, 158); XCTAssertEqual(p.spitzen().count, 3); XCTAssertNotNil(p.erholung)
        XCTAssertEqual(p.ausgeduennt(50).hoechster?.puls, 158)
    }

    // MARK: Speichern

    func testSpeichernLadenUndDefekteDatei() throws {
        let s = Sicherung(ordner: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        var d = Beispiel.daten(heute: t0.addingTimeInterval(86400 * 14)); d.beginnen(.ok, gefuehl: 2, jetzt: t0)
        XCTAssertGreaterThan(d.trainings.count, 20)
        try s.schreiben(d); XCTAssertEqual(s.laden(), d)
        try Data("kaputt".utf8).write(to: s.datei); XCTAssertEqual(s.laden(), d)
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: s.ordner.path).contains { $0.hasPrefix("unlesbar") })
        XCTAssertThrowsError(try Sicherung.lesen(Data(#"{"version":99}"#.utf8)))
    }
    func testFormat() {
        XCTAssertEqual(Format.zahl(62.5), "62,5"); XCTAssertEqual(Format.zahl(70), "70"); XCTAssertEqual(Format.gross(24900), "24.900")
        XCTAssertEqual(Format.eingabe("12345,678"), "123,67"); XCTAssertEqual(Format.gewicht("62,5"), 62.5); XCTAssertNil(Format.gewicht(""))
        XCTAssertEqual(Format.prozent(7.14), "+7 %"); XCTAssertEqual(Format.stunden(245), "4:05 h")
    }
}
