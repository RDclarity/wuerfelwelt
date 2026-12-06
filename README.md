# Würfelwelt

Ein 3D-Blockspiel im Browser: abbauen, bauen, Werkzeuge und Waffen herstellen, ein Dorf mit Bewohnern – und nachts gegen die Schattlinge überleben.

**Spielen:** https://rdclarity.github.io/wuerfelwelt/

## Steuerung

| Computer | Handy | Aktion |
|---|---|---|
| WASD | Joystick links | Laufen (Shift / Joystick ganz drücken = rennen) |
| Maus | Wischen rechts | Umschauen |
| Leertaste | ⤒ | Springen |
| Linksklick halten | ⛏️ halten | Abbauen / Angreifen |
| Rechtsklick | 🧱 | Bauen / Essen / Bogen schießen |
| 1–9 / Mausrad | Kästchen oben antippen | Gegenstand wählen |
| E | 🛠️ | Herstellen |
| Esc | ⏸ | Pause |

## Speichern

Der Spielstand wird auf dem Gerät und online gespeichert. Jeder Spieler bekommt einen **Spielcode**
(steht im Menü und in der Pause). Mit „Spielcode eingeben“ spielt man auf einem anderen Gerät weiter.

Online-Speicher: Supabase, eigenes Schema `wuerfelwelt` (siehe `supabase/wuerfelwelt_spielstaende.sql`).
Von außen erreichbar sind nur die Funktionen `wuerfelwelt_save` und `wuerfelwelt_load`, jeweils nur mit dem passenden Code.
Der Schlüssel in `index.html` ist der öffentliche „publishable“ Schlüssel – der darf im Code stehen.

Das ganze Spiel steckt in einer einzigen Datei: `index.html`.
