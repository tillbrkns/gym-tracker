# Gym-Tracker: Design und Funktionen

Stand: 26. Dezember 2026

Persönlicher Gym-Tracker fürs iPhone. Zuerst als klickbarer Entwurf, danach als App in Xcode.

**So liest du die Datei**

- Ohne Kennzeichnung: von dir gewünscht oder gewählt, oder so im Entwurf, den du gesehen hast.
- *(Vorschlag)*: Idee von Claude, von dir noch nicht ausdrücklich bestätigt.
- *(offen)*: noch nicht entschieden, gesammelt in Abschnitt 5.
- Alle Gewichte, Pulswerte und Trainingszahlen in den Entwürfen sind Beispiele.

## 1. Kurzfassung

- Du wählst Oberkörper oder Unterkörper, tippst eine Übung an und trägst jeden Satz mit Gewicht und Wiederholungen ein.
- Die App zeigt zu jedem Satz den Wert vom letzten Mal.
- Bis zu 3 Gyms sind möglich, aber freiwillig. Gewichte an verschiedenen Maschinen werden vergleichbar gemacht.
- Puls, Schlaf und weitere Werte kommen aus Apple Health. So siehst du, ob du messbar fitter wirst.
- Der Look ist ruhig und wohltuend: kräftige Farben, Glaskarten und eine leuchtende, schwebende Person.

## 2. Design

### 2.1 Stil

- Ruhig, Richtung Wellness, zum Wohlfühlen. Die frühere sehr dunkle Fassung gilt nicht mehr.
- Liquid Glass: durchsichtige Karten mit hellem Rand. Ober- und Unterkörper haben verschiedene Glastöne.
- Kein oranger Knopf. Hauptknöpfe sind weiß.
- Wenig Text und wenig Ablenkung während des Trainings.

### 2.2 Farben

Es gibt vier Farbwelten. Grün (Tiefer Wald) ist raus.

| Farbwelt | Verlauf oben | Mitte | unten | Schrift | Schrift auf Knöpfen |
|---|---|---|---|---|---|
| Atlantik | `#2f6fab` | `#154a80` | `#2c6a9f` | `#ffffff` | `#0b3a68` |
| Burgunder | `#a63c4b` | `#8a2436` | `#9c404c` | `#ffffff` | `#5a0c1e` |
| Schwarz-Weiß | `#3b3b3c` | `#111112` | `#2c2c2d` | `#ffffff` | `#111112` |
| Orange-Gelb | `#f9a63a` | `#f08422` | `#ffd24a` | `#331500` | `#331500` |

- **Regler „Farbintensität“** in den Einstellungen: 40 % (sanft) bis 100 % (kräftig), in 5er-Schritten, Standard 100 %. Der Farbton bleibt gleich, nur die Sättigung sinkt.
- Orange-Gelb wird beim Abschwächen etwas heller, weil es sonst braun wirkt.
- Bei Schwarz-Weiß ist der Regler gesperrt.
- Jedes Gym bekommt eine eigene Farbe, und beim Wechsel färbt sich die ganze App um. *(Vorschlag)*

### 2.3 Schrift

- **Familjen Grotesk** (kostenlos, Google Fonts), ausgesucht nach deinem Beispielbild. Sie ist die ähnlichste gefundene Schrift, vermutlich nicht genau dieselbe.
- **Fett:** Überschriften, Ober- und Unterkörper, Übungsnamen in den Boxen, Gewichte, wichtige Zahlen und große Knöpfe.
- **Normal:** kleine Zusatztexte wie „zuletzt Montag“.

### 2.4 Die leuchtende Person

- Athlet ohne Haare, mit natürlichem, sportlichem Körper.
- Weich und geisterhaft leuchtend, ohne harte Ränder. Sie schwebt langsam auf und ab.
- Drei Posen nach dem Vorbild des Silver Surfers: **Aufstieg**, **Surfen**, **Schritt nach oben**.
- Bei jedem Öffnen der App kommt die nächste Pose. *(Vorschlag)*
- Sie steht auf dem Start hinter den durchsichtigen Karten und noch einmal auf „Geschafft“.

### 2.5 Übungsbilder

- Nahaufnahme der aktiven Muskelgruppe statt der Übungsausführung.
- Muskelfarbe „Licht“: weich und hell im Ton der Farbwelt, mit ganz leichtem Pulsieren.
- Für jede Übung hast du ein Bild ausgesucht (Liste in 3.3).

### 2.6 Bedienung

- Große Tippflächen, mindestens 44 Punkte hoch.
- Vier Bereiche unten: **Training, Verlauf, Körper, Erfolge**. Plan und Einstellungen liegen oben rechts auf dem Start.
- Ist am iPhone „Bewegung reduzieren“ aktiv, stehen Person und Muskeln still.

## 3. Funktionen

### 3.1 Ablauf eines Trainings

1. **Start:** „Was ist heute dran?“, darunter groß untereinander Oberkörper und Unterkörper. Darüber die Gym-Auswahl, falls du Gyms angelegt hast. Die Karte, die als Nächstes dran ist, leuchtet etwas heller.
2. **Gefühl vorher:** Die Frage erscheint einmal und lässt sich nicht überspringen. Skala 1 bis 5 ohne Smileys, 1 = schlecht, 5 = sehr gut. Mit dem Antippen beginnt die Trainingszeit. Bei schlechtem Schlaf und Gefühl 1 oder 2 folgt ein kurzer, unverbindlicher Hinweis „Heute leichter?“.
3. **Alle Übungen:** Boxen in Zweierreihen, nur Bild und Name. Fertige haben einen Haken. Die Reihenfolge ist frei.
4. **Übung:** Sätze eintragen (siehe 3.2). Nach dem letzten Satz geht es zurück zu allen Übungen, falls ein Gerät besetzt ist.
5. **Gefühl nachher:** „Training beenden“ hält das Ende der Trainingszeit fest. Dann kommt die Frage, wie es dir nach dem Training geht. „Doch noch weitertrainieren“ führt zurück.
6. **Geschafft:** Dauer mit Uhrzeiten (z. B. „62 min, 17:32 bis 18:34“), bewegtes Gewicht, neue Bestwerte, Gefühl vorher und nachher nebeneinander, Pulskurve. Waren alle Sätze einer Übung voll, steht hier ein ruhiger Tipp für mehr Gewicht beim nächsten Mal. Auf der Übungsseite steht er nicht.

Wie viele Trainings du in der Woche schon geschafft hast, steht nicht auf dem Start. Das gehört in die Habits-App.

### 3.2 Sätze eintragen

| Funktion | Verhalten |
|---|---|
| Ziel | Steht unter dem Namen, z. B. „2 Sätze mit 8 bis 12 Wdh.“ Eine Vorgabe für heute („Heute +2 Wdh.“) gibt es nicht. |
| Letztes Mal | Gilt für jeden Satz einzeln, z. B. Satz 1: 70 kg × 10, Satz 2: 75 kg × 7. Nur das letzte Training, kein langer Verlauf. |
| Gewicht | Plus und Minus, oder Zahl antippen und eintragen. Schritte: 2,5 kg, bei leichten Gewichten bis 14 kg 1 kg. |
| Wiederholungen | Tasten von 7 bis 13, links und rechts ein kleines − und + für weniger oder mehr. Bei Bauchübungen liegen sie höher, rund um den letzten Wert. |
| Weitere Sätze | Mit „+ Satz“ bis zu 6, einzelne lassen sich entfernen. |
| Aufwärmen | Eigener Reiter „Warm“ vor Satz 1. Gewicht und Wiederholungen frei eintragen, bis zu 3 Aufwärmsätze. Sie zählen nicht zum Ziel. |
| Speichern | Jeder Satz wird sofort auf dem iPhone gespeichert, auch ohne Internet. Nach Schließen oder Absturz geht es an derselben Stelle weiter. |
| Puls | Wird während des Trainings nicht angezeigt. Du siehst ihn erst danach auf „Geschafft“ und unter „Körper“. |
| Trainingszeit | Beginn und Ende werden von selbst gemerkt, damit der Puls später zugeordnet werden kann. Für einzelne Sätze musst du nichts starten, Zeiten je Satz gibt es nicht. |

### 3.3 Trainingsplan

Ziel ist überall 2 × 8 bis 12, bei Bauch 2 × 15 bis 20 *(Vorschlag)*. Beides ist im Plan änderbar.

| Oberkörper | Art | Bild |
|---|---|---|
| Schrägbank | freies Gewicht | 2 |
| Butterfly | Gerät | 1 |
| Latzug | Gerät | 3 |
| Rudern am Kabel | Gerät | 1 |
| Butterfly reverse | Gerät | 1 |
| Seitheben | freies Gewicht | 2 |
| Trizeps am Kabel | Gerät | 1 |
| Bizeps | freies Gewicht | 2 |
| Crunches in der Maschine | Gerät | 1 |

| Unterkörper | Art | Bild |
|---|---|---|
| Beinpresse | Gerät | 3 |
| Beinstrecker | Gerät | 1 |
| Beinbeuger | Gerät | 2 |
| Rumänisches Kreuzheben | freies Gewicht | 1 |
| Wadenheben | Gerät | 3 |
| Leg Raises an der Klimmzugstange | ohne Gewicht, Zusatzgewicht möglich | 2 |

- „Bild“ ist deine Nummer von der Seite mit den Muskelbildern.
- Die Einteilung in Gerät und freies Gewicht stammt aus dem Entwurf. *(Vorschlag)*
- Am Unterkörper-Tag kommen nur die Leg Raises von dir, die anderen fünf sind Platzhalter. *(Vorschlag)*
- Kniebeuge (Bild 2) ist vorerst raus, weil du sie gerade nicht machst.
- Hip Thrust machst du nicht, deshalb steht es nicht im Plan.
- Bauch ist bei jedem Training dabei. Crunches am Oberkörper-Tag und Leg Raises am Unterkörper-Tag ist Claudes Lesart deiner Nachricht. *(Vorschlag)*
- Rudern hat im Funktions-Prototyp vier Varianten mit getrennten Werten: Kabel, Maschine, T-Bar, Langhantel. Im Layout gibt es bisher nur Kabel. *(Vorschlag)*
- Bankdrücken (Bild 1) und Schulterdrücken (Bild 2) haben schon Bilder, stehen aber noch nicht im Plan. *(offen)*

**Plan bearbeiten:** Übungen hinzufügen, umsortieren und entfernen. Je Übung einstellbar: Art, Sätze, Wiederholungen, Aufwärmsätze, Gewichtsschritt sowie eine Notiz je Gym, z. B. „Sitz 4, breiter Griff“. Dazu ein Wochenziel für die Serie, im Entwurf 4 Trainings.

### 3.4 Mehrere Gyms und Maschinen

- Bis zu 3 Gyms, freiwillig, mit eigenen Namen.
- **Standort:** Die App erkennt beim Öffnen, in welchem Gym du bist. Das gefällt dir besonders gut. Fest eingeplant für die iPhone-App, im Prototyp wählst du das Gym von Hand.
- **Anderes Gym:** Beim ersten Training dort wird deine Stärke mit der aus dem bisherigen Gym gleichgesetzt. Machst du dort später mehr, zählt das als Verbesserung.
- **Andere Maschine im selben Gym:** Du tippst auf „Andere Maschine als sonst“ und trainierst normal, die App gleicht das Gewicht an. Die Maschine kannst du benennen.
- Du siehst immer die echten Kilo der Maschine, an der du stehst. Umgerechnet wird für die Auswertung. *(Vorschlag)*
- Beim allerersten Mal an einer Maschine gibt es noch keinen Gewichtsvorschlag. Du nimmst ein Gewicht, das sich so schwer anfühlt wie sonst.
- Hast du dich woanders verbessert, zeigt die App, was das an dieser Maschine etwa bedeutet. *(Vorschlag)*
- Es bleibt bei einer Kurve pro Übung. Darunter steht, welche Gewichte sich an deinen Maschinen gleich schwer anfühlen. *(Vorschlag)*
- Freie Gewichte brauchen keine Umrechnung, sie gelten überall. Eingestellt sind Schrägbank, Bankdrücken, Seitheben, Bizeps, Kniebeuge und Rumänisches Kreuzheben, dazu Rudern mit der Langhantel. Im Plan umstellbar. *(Vorschlag)*

**Beispiel Latzug:** Gym 1 mit 70 kg × 10 entspricht Gym 2 mit 35 kg × 10, der Faktor ist 0,5. Schaffst du in Gym 2 dann 37,5 kg × 10, bist du rund 7 % stärker. In Gym 1 wären das etwa 75 kg × 10.

**Genauer Abgleich** *(Vorschlag)*: Jede Maschine bekommt einen Umrechnungsfaktor. Er wird über die ersten drei Wechsel zu dieser Maschine gemittelt und dadurch genauer. Warst du am selben Tag für diese Übung schon an einer anderen Maschine, zählt der Wert wegen der Ermüdung nur, solange es keinen besseren gibt.

### 3.5 Auswertung

Die Funktionen der Auswertung gefallen dir sehr gut.

**Verlauf**

- Kleine Kacheln pro Übung, zwei nebeneinander, umschaltbar zwischen Ober- und Unterkörper: Name, kleine Kurve, letzter Wert, Steigerung in Prozent.
- Antippen öffnet die Übung groß: Bestwert, Kurve, letzte Trainings.
- **Woche:** bewegtes Gewicht, Sätze und Trainingszeit im Vergleich zur Vorwoche, Sätze pro Muskel, stärker gewordene Übungen.

**Körper**

- Pulskurve übers Training mit Uhrzeiten und Schnitt. Darunter steht, wann der Puls am höchsten war, z. B. „um 18:00 Uhr, 158“. Einen Puls je Übung gibt es nicht.
- „Wirst du fitter?“: Erholung in 1 Minute, Ruhepuls.
- Außerdem Schlaf, Körpergewicht, Tageserholung (HRV) und Ausdauer (VO₂max).
- Zusammenhänge, z. B. Schlaf und Kraft, Gefühl und Kraft.

**Erfolge**

- Wochenserie mit Flamme wie bei Duolingo, dazu der eigene Rekord.
- Abzeichen für bewegtes Gewicht, Bestwerte und Wochen am Stück.
- Neueste Bestwerte. Neben dem besten Kraftwert auch höchstes Gewicht und meiste Wiederholungen bei einem Gewicht. Neue erscheinen erst auf „Geschafft“.
- **Auszeit:** Urlaub oder Krankheit lässt sich markieren, dann reißt die Wochenserie nicht ab.

**So wird Leistung berechnet:** Gewicht × (1 + Wiederholungen ÷ 30), vom besten Satz. 50 kg × 11 ergibt 68,3 und 55 kg × 8 ergibt 69,7. Weniger Wiederholungen mit mehr Gewicht können also Fortschritt sein. Es ist eine Schätzung und passt am besten bis etwa 10 Wiederholungen.

### 3.6 Verbindungen

- **Apple Health (Pflicht für dich):** Puls, Ruhepuls, Schlaf und Körpergewicht lesen, Trainings speichern. Einzeln an- und abschaltbar.
- **Habits-App:** Ein fertiges Training wird automatisch übertragen. Übertragen werden Datum, Ober- oder Unterkörper und Dauer. *(Umfang: Vorschlag)*
- **Pulsmesser:** Auswahl zwischen Apple Watch, AirPods Pro 3 und Brustgurt.

### 3.7 Backup

- Alle Trainings lassen sich mit einem Tipp als Datei sichern und wieder einlesen.

### 3.8 Später, nach der ersten iPhone-Version

- Schnellstart über Widget oder Action-Button.
- Apple-Watch-App samt Abgleich über iCloud.
- Große Fitness-Übersicht: Kraft, Ausdauer, Erholung und Konstanz über 4, 8 und 12 Wochen.

### 3.9 Angesehen und nicht gewählt

Aus den Vorschlägen von Google und ChatGPT vom 26. Dezember: Geräte-Einstellungen unter dem Übungsnamen, Wiederholungen in Reserve (RIR), Aufwärm-Vorschlag, Ersatzübung bei besetztem Gerät, Notiz zum Training oder „Warum war's schwer?“. Die Notiz je Gym im Plan (3.3) bleibt.

### 3.10 Vorerst raus

- **Pausentimer:** Kommt vorerst nicht in die iPhone-App, auch nicht auf den Sperrbildschirm. Er machte zu viele Probleme, und du findest ihn nicht nützlich (26. Dezember). Im klickbaren Layout kann er noch zu sehen sein.

## 4. Was es schon gibt

| Teil | Stand |
|---|---|
| Klickbares Layout | Zeigt alle Seiten im aktuellen Design, mit Beispieldaten. Automatisch getestet, noch nicht auf einem iPhone. |
| Funktions-Prototyp | Speichert echte Trainings, hat aber noch das alte Aussehen und zum Teil den alten Ablauf: keine fertigen Bauchübungen, Gefühl mit Smileys und überspringbar. |
| Andere Maschine und Umrechnung | Im Funktions-Prototyp eingebaut, samt Auswahl von bis zu 3 Gyms. Mit Beispieltrainings getestet. Deine bisherigen Trainings zählen für Gym 1. |
| Apple Health, Habits, Standort | In der iPhone-App eingebaut, mit echten Daten noch nicht geprüft. |
| Neue Funktionen vom 26. Dezember | Im klickbaren Layout eingebaut und nach dem Layout in die iPhone-App übernommen: sofortiges Speichern bei jedem Satz, − und + bei Wiederholungen, Auszeit, Backup, hellere Karte, weitere Bestwerte, Tipp auf „Geschafft“, „Heute leichter?“. Echtes Speichern und Backup gibt es erst in der iPhone-App. |
| iPhone-App in Xcode | Fertig gebaut, ohne Pausentimer, seit 26. Dezember auf dem iPhone. |

## 5. Noch offen

1. **Eigene App oder Teil der Habits-App?** Du willst in Xcode Platz für zwei weitere Apps behalten. Claude empfiehlt einen eigenen Bereich in der Habits-App.
2. **Unterkörper-Plan:** Welche Übungen machst du wirklich?
3. **Bankdrücken und Schulterdrücken:** Sollen sie in den Oberkörper-Plan?
4. **Pulsmesser:** Womit misst du deinen Puls?
5. **Namen der Gyms.**
6. **Farbe pro Gym** und **wechselnde Pose** beim Öffnen: Passt beides so?
7. **Freie Gewichte:** Machst du eine der Übungen aus der Liste in 3.4 an einer Maschine?
8. **Apple Health** früh mit deinem Entwickler-Account testen.

## 6. Links und Dateien

- [Klickbares Layout aller Seiten](https://claude.ai/artifact/7hP8vXQEniAUGMYCQibbfZ)
- [Funktions-Prototyp](https://claude.ai/code/artifact/47101a91-ec7f-48a8-b4c8-baab4fb71c33)
- [Farben und Stil](https://claude.ai/artifact/QdRZDjSYTaZSeHLhg3hBrz)
- [Design System](https://claude.ai/artifact/AH4W4H5bXYrGnBmUxV38Nr)
- [Muskelbilder zur Auswahl](https://claude.ai/artifact/ErhiW9sXWUtLt1WBLkYSqU)

In diesem Repo:

| Ordner | Inhalt |
|---|---|
| `docs/entwurf/layout/` | Quellen des klickbaren Layouts, alle Farbwerte in `farben.js` |
| `docs/entwurf/funktions-prototyp/` | Erster Prototyp als Webseite |
| `docs/bilder/` | Bildschirmfotos der App mit Beispieldaten |
