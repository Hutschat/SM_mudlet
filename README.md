# MagicMud – Mudlet-Paket

Das **MagicMud** ist ein deutschsprachiges Fantasy-MUD, in dem Schüler spielen und die Programmiersprache LPC lernen. Dieses Repository enthält die Oberfläche für den MUD-Client [Mudlet](https://www.mudlet.org).

## So kommst du ins Spiel

| | |
|---|---|
| Server | `magicmud.de` |
| Port | `3000` |

In Mudlet ein neues Profil mit diesem Server und Port anlegen und verbinden. Das Paket installiert sich beim ersten Login von selbst und hält sich danach aktuell.

## Was das Paket mitbringt

- **Balken** für Lebenspunkte, Magiepunkte und Gift.
- **Karte**, die sich beim Laufen von selbst zeichnet. Jeder Raum erscheint, sobald du ihn betrittst. Manche Orte lassen sich nicht kartieren, zum Beispiel Holodecks, Schiffe und Arbeitszimmer.
- **Speedwalk**: Nach einem Doppelklick auf einen Raum der Karte läuft dein Charakter dorthin.
- **Ebenen-Fenster** mit einem Reiter je Ebene.
- **Anordnung nach Wunsch**: Mit den Knöpfen über der Karte tauschst du Karte und Ebenen oder koppelst sie in eigene Fenster ab. Beide Fenster haben dann eine eigene Eingabezeile, das Ebenen-Fenster auch Knöpfe für die Schriftgröße (A-, A+). Mudlet merkt sich deine Wahl.
- **Raumtypen**: k Kneipe (gelb), l Laden (grün), p Post (blau), g Gilde (rot), h Haus (grau), a Transporter (türkis). Ein Großbuchstabe steht für ein Sehertor.

## Befehle im Spiel

| Befehl | Wirkung |
|---|---|
| `gui aus` / `gui an` | entfernt die Oberfläche oder holt sie zurück |
| `ebenenfenster an` / `aus` | zeigt Ebenen nur noch im Ebenen-Fenster oder wieder überall |
| `gmcp aus` / `an` | schaltet die Datenübertragung an Mudlet ganz ab oder wieder an |

## Für Entwickler

Aufbau des Pakets, neue Versionen und die GMCP-Daten: siehe [ENTWICKLUNG.md](ENTWICKLUNG.md).

Lizenz: MIT, siehe [LICENSE](LICENSE).
