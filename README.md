# Dachkante

Ein Parkour-Spiel in Ego-Perspektive: mit Greifhaken, Wallrun und Doppelsprung durch die Stadt.
Gebaut mit Godot 4.8, die Modelle mit Blender 5.3.

![Die Stadt](previews/1_uebersicht.png)

## Starten

`project.godot` in Godot 4.8 öffnen und F5 drücken.

## Steuerung (in den Einstellungen änderbar)

| Taste | Aktion |
|---|---|
| WASD | Laufen |
| Shift | Gehen |
| Leertaste | Sprung, Doppelsprung, vom Seil abspringen |
| Linke Maustaste | Schwingen |
| Rechte Maustaste | Zip zum Ziel |
| Strg | Rutschen, in der Luft Stampfer |
| E | Dash |
| R | Neustart |
| Esc | Pause |

## Modelle neu erzeugen

Die Stadt entsteht aus `blender/section_01.py`, der Arm aus `blender/hand.py`, zum Beispiel:

```
blender --background --factory-startup --python blender/section_01.py
```
