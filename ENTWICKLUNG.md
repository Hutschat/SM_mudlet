# Entwicklung des Mudlet-Pakets

Das Paket ist aus [EL_mudlet](https://github.com/Hutschat/EL_mudlet) entstanden. Der Server-Teil liegt in SM_mudlib in `std/player/gmcp.c`.

## Inhalt
- `src/*.lua`: Skripte des Pakets, in Namensreihenfolge geladen
  - `00_init.lua`: Grundgerüst, Event-Handler, Reaktion auf `gui aus`
  - `01_gui.lua`: rechte Spalte mit Balken, Knöpfen, Karte und Ebenen; die Anordnung liegt in `magicmud_fenster.lua` im Mudlet-Profil
  - `02_chat.lua`: Ebenen-Fenster mit Reitern
  - `03_mapper.lua`: Karte aus `Room.Info`, Speedwalk
  - `04_generic_mapper.lua`: entfernt Mudlets allgemeinen Text-Mapper
  - `99_start.lua`: baut die Oberfläche auf
- `build.py`: baut `MagicMud.mpackage`
- `VERSION`: Paketversion

## Neue Version
Aufbau der Nummer: `Neues.Erweiterung.Kleines`.

1. `VERSION` hochzählen und `python3 build.py` ausführen.
2. `MagicMud.mpackage` mit einchecken.
3. Den Stand als eigenen Branch `paket-v<Version>` pushen (z. B. `git push origin HEAD:refs/heads/paket-v1.0.1`). Die Adresse vorher nicht aufrufen, sonst merkt sich der Zwischenspeicher ein „nicht gefunden“.
4. Erst danach in SM_mudlib `SM_MUDLET_VERSION` in `sys/player/gmcp.h` auf denselben Wert setzen und die Mudlib neu laden.

Der Server schickt nach dem Login per GMCP `Client.GUI` mit Version und Adresse
`https://raw.githubusercontent.com/Hutschat/SM_mudlet/paket-v<Version>/MagicMud.mpackage`.
Mudlet installiert das Paket, wenn es fehlt, und aktualisiert es, wenn sich die Version ändert. Das Repository muss dafür öffentlich sein.

Wer den Aufbau der Oberfläche ändert, zählt `G.layout` in `01_gui.lua` hoch, damit sie nach einem Update neu gebaut wird.

## GMCP-Daten
| Nachricht | Felder |
|---|---|
| `Char.Vitals` | `hp`, `maxhp`, `sp`, `maxsp`, `poison`, `maxpoison` |
| `Room.Info` | `num` (feste Raumnummer aus dem Pfad), `nr` (Nummer im Mapmaster, nur Anzeige), `id`, `name`, `area`, `exits` (`{Richtung: num}`, 0 = Ziel unbekannt), `offsets` (`{Richtung: [x, y, z]}`), `symbol`, `via`, `pos` |
| `Room.Info` an nicht kartierbaren Orten | nur `name`, `area` und `nomap: 1` |
| `Comm.Channel.Text` | `channel`, `name`, `talker`, `text`, `message`, `emote`, `zeit` |
| `Client.GUI` | `version`, `url` |
| `SM.gui` | `aktiv` (0 nach `gui aus`) |
| `SM.modus` | `brief` (0 lang, 1 kurz, 2 ultrakurz) |

## Karte
- **Befehlswege:** Bewegt ein Raum den Spieler über einen Befehl weiter (z. B. „kletter über stamm“), schickt der Server den Weg als `via`. Mit der Raum-Property `P_MAP_EXITS` legt man Richtung und Abstand fest: `([ "kletter über stamm": ({ "/d/.../raum", "osten", 1 }) ])`.
- **Inseln:** `P_MAP_POS` im Hafenraum gibt an, wo ein anderer Raum von dort aus liegt: `({ "/d/.../hafen", Felder nach Osten, Felder nach Norden })`.
- **Abstand normaler Ausgänge:** `EX_OFFSET` in `AddExit()`.
- `lua SM.map.relayout()` in Mudlet ordnet die ganze Karte vom aktuellen Raum aus neu an.
