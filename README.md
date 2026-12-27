# Gym-Tracker

Persönlicher Gym-Tracker fürs iPhone: Ober- oder Unterkörper wählen, Übung antippen, Sätze eintragen. Geschrieben in SwiftUI, ab iOS 17, ohne fremde Bibliotheken.

| Start | Übung | Verlauf | Erfolge |
|---|---|---|---|
| ![Start](docs/bilder/01-start.jpg) | ![Übung](docs/bilder/04-uebung.jpg) | ![Verlauf](docs/bilder/06-verlauf.jpg) | ![Erfolge](docs/bilder/11-erfolge.jpg) |

Alle Zahlen auf den Bildern sind Beispiele.

## Funktionen

- Sätze, Wiederholungen und Aufwärmsätze, dazu der Wert vom letzten Mal für jeden Satz
- Bis zu 3 Gyms mit eigener Farbe, auf Wunsch am Standort erkannt
- Gewichte an verschiedenen Maschinen werden für den Verlauf umgerechnet
- Verlauf je Übung, Wochenrückblick, Bestwerte, Wochenserie und Auszeit
- Apple Health: Puls, Ruhepuls, Schlaf, HRV, Ausdauer und Gewicht lesen, Trainings speichern
- Fertiges Training wird in der Habits-App abgehakt, ohne Internet später nachgeholt
- Speichert jeden Satz sofort auf dem iPhone, Backup als Datei

Mehr dazu in [docs/design-und-funktionen.md](docs/design-und-funktionen.md).

## Starten

Du brauchst Xcode und [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
brew install xcodegen
xcodegen generate
open GymTracker.xcodeproj
```

- **Simulator:** iPhone auswählen und Play drücken. Mit dem Startargument `-beispiel` erscheinen Beispieldaten, mit `-leer` eine leere App. In beiden Fällen wird nichts gespeichert.
- **iPhone:** iPhone als Ziel wählen und Play drücken. Bei einem anderen Apple-Account `DEVELOPMENT_TEAM` und die Bundle-ID in `project.yml` anpassen. Mit kostenlosem Account läuft die App 7 Tage, danach neu aufspielen und nicht löschen, dann bleiben die Trainings erhalten.
- **Tests:** in Xcode mit `Cmd + U`.

## Habits verbinden

Die Zugangsdaten gehören in `GymTracker/Dienste/HabitsZugang.swift`. Im Repo sind die Felder absichtlich leer. Damit ausgefüllte Werte nicht versehentlich mitkommen, vor dem Ausfüllen einmal ausführen:

```sh
git update-index --skip-worktree GymTracker/Dienste/HabitsZugang.swift
```

## Aufbau

| Ordner | Inhalt |
|---|---|
| `GymTracker/Kern` | Daten, Trainingsablauf und Rechenlogik, ohne Oberfläche |
| `GymTracker/Dienste` | Speichern, Apple Health, Standort, Habits |
| `GymTracker/Oberflaeche` | Alle Seiten |
| `GymTracker/Assets.xcassets` | Icon, Figur und Muskelbilder |
| `Geteilt` | Farbwelten und Schrift |
| `KernTests` | Tests der Rechenlogik |
| `docs` | Beschreibung, Bilder und frühere Entwürfe |

`GymTrackerAnsicht` enthält die ganze App als eine Ansicht. So lässt sie sich später in eine andere App einbauen.

## Lizenzen

Schrift Familjen Grotesk: SIL Open Font License, siehe `Geteilt/Schriften/OFL.txt`. Körperdaten der Bilder: MakeHuman, CC0.
