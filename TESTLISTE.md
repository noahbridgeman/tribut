# Testliste

Alles hier kann nur ein Mensch beurteilen. Regeln, Bots, Online-Ablauf und Bildrate sind automatisch geprüft.
Zusammen dauert es ungefähr 40 Minuten. Es reicht, zu jeder Zeile „gut“ oder ein Stichwort zu notieren.

So startet das Spiel auf Noahs Mac (Terminal, im Projektordner, Zweig `modi`):

```bash
.tools/godot/Godot.app/Contents/MacOS/Godot --path .
```

## Allein (etwa 25 Minuten)

1. **Bewegung:** Laufen, Sprinten, Rutschen, Springen und Haken. Fühlt sich etwas träge oder zu schnell an?
2. **Waffen:** Gegen Bot, Übungsziel. Mit dem Mausrad alle 13 Waffen durchgehen. Stimmen Rückstoß, Zielen und Klang?
3. **Bots:** je ein Duell gegen Leicht, Mittel und Schwer. Passt der Abstand zwischen den Stufen?
4. **Karten:** im Menü jede der 12 Karten wählen und kurz hineinlaufen. Welche gefällt nicht? Bleibt man irgendwo hängen?
5. **Modi:** je einige Runden Klassisch, Reverse, Random und Arena.
6. **Granate, Rauch, Killcam:** Ist die Killcam verständlich, stört die Zeitlupe?
7. **Siegerehrung:** ein Duell mit 3 Siegkills zu Ende spielen. Ist das Blut so in Ordnung?
8. **Menüs:** Steuerung umbelegen, Vollbild an und aus. Ist alles gut lesbar?
9. **Ton:** Ist etwas zu laut, zu leise oder nervig?

## Zu zweit (etwa 15 Minuten, zwei Macs)

Solange es kein fertiges Paket gibt, braucht der zweite Mac Godot 4.8 und dieses Projekt.

10. Im selben WLAN: Vermittler leer lassen, Duell eröffnen, der andere gibt die Adresse ein. Fragt macOS wegen der Firewall?
11. Ein ganzes Duell spielen. Ruckelt oder springt der Gegner? Zählen Treffer so, wie man es erwartet?
12. Über das Internet geht es erst, wenn ein öffentlicher Vermittler feststeht.

## Zu entscheiden

- **Paket zum Herunterladen:** Dafür müssen die Exportvorlagen von Godot geladen werden (1,35 GB).
- **Vermittler:** Wo soll er laufen, damit Codes auch über das Internet gehen?
- **Forum:** Es ist links-rechts gespiegelt, alle anderen Karten sind um die Mitte gedreht. So lassen oder angleichen?

## Von mir entschieden, leicht zu ändern

- Geortete Gegner bekommen eine rote Raute, auch durch Wände.
- Im Hauptmenü schaut die Kamera auf allen Karten außer dem Forum einem Bot über die Schulter.
- Bei „Zufall“ zeigt das Menü das Forum, die Karte wird erst beim Start gezogen.
- Liegt eine Taste schon auf einer anderen Aktion, tauschen beide.
- Die Werte im Endbildschirm gelten bei Serien für die ganze Serie.
