# Ethos Bremslicht

Lua-Quelle für FrSky-Fernsteuerungen mit **Ethos** (getestet auf X20S mit Ethos 26.2), die ein Bremslicht für RC-Cars schaltet.

Das Skript überwacht einen Steuerknüppel (z. B. Gas). Wird er schnell in Richtung 0 % zurückgenommen – vorwärts wie rückwärts –, schaltet die Quelle **„Bremslicht“** für eine einstellbare Zeit ein.

## Funktionsweise

- Ausgang: **+100 %** = Licht an, **−100 %** = Licht aus
- Auslösung, wenn der Knüppelwert innerhalb des **Zeitintervalls** um mindestens die **Triggerschwelle** in Richtung 0 fällt
- Ein schneller Wechsel von vorwärts nach rückwärts (Nulldurchgang) zählt ebenfalls als Bremsen
- Erneutes Bremsen während der Haltezeit startet die Haltezeit neu
- Langsames Gaswegnehmen löst nicht aus

## Installation

1. `scripts/bremslicht/main.lua` auf die Funke kopieren nach `/scripts/bremslicht/main.lua`
2. Funke neu starten
3. Unter **Modell → Lua** die Quelle **„Bremslicht“** aktivieren

## Einstellungen

Im Menü **Modell → Lua → Bremslicht** (pro Modell gespeichert):

| Parameter          | Bereich        | Standard | Bedeutung                                              |
|--------------------|----------------|----------|--------------------------------------------------------|
| Eingabe (Knüppel)  | beliebige Quelle | erster Analogeingang | überwachter Steuerknüppel – bitte anpassen |
| Triggerschwelle    | 1–200 %        | 30 %     | nötiger Abfall in Richtung 0                           |
| Zeitintervall      | 20–2000 ms     | 200 ms   | Zeitfenster, in dem der Abfall passieren muss          |
| Haltezeit          | 0,0–30,0 s     | 1,5 s    | so lange bleibt das Licht nach dem Auslösen an         |
| Auch rückwärts     | ein/aus        | ein      | auch bei Rückwärtsfahrt auslösen                       |

## Verwendung

Die Quelle „Bremslicht“ direkt in einem Mischer für den LED-Kanal verwenden (Gewichtung 100 %).
Alternativ als Bedingung über einen Logikschalter: **a > x**, a = Bremslicht, x = 0.

## Lizenz

[MIT](LICENSE)
