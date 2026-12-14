# Eigene Blender-Modelle + Sollumz/MLO-Export

Eigene einfache 3D-Modelle, per Blender-Python gebaut (100% Selfmade):
Wartburg-Schild, Rathaus-Schild, Feuerwehr-Schild E57, Polizei-Schild,
Opel-Schild, Weihnachtsmarkt-Bude. Dateien je Modell: `.blend`, `.obj`, `.fbx`
plus Vorschaubild `.png`.

## So werden daraus FiveM-Stream-Dateien
1. Blender mit Sollumz-Addon oeffnen, Modell aus `modelle/` importieren.
2. Als Drawable (.ydr) exportieren, Archetyp in .ytyp eintragen, Kollision (.ybn) erzeugen.
3. In CodeWalker platzieren oder .ymap mit Sollumz schreiben, Export nach `../stream/`.
4. In `fxmanifest.lua` die `data_file 'DLC_ITYP_REQUEST'`-Zeile aktivieren.
5. Live-Test auf Daniels Server (MariaDB/txAdmin/Cfx.re-Key).

Ehrlich: Die Modelle sind gebaut; echte .ydr/.ytyp/.ymap-Stream-Dateien und
MLO-Innenraeume brauchen Sollumz/CodeWalker und den Live-Test.
