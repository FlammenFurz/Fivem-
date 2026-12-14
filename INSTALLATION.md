# Eisenach RP – Installation (Windows, Schritt für Schritt)

Alles per Datenbank, eine SQL-Datei, 100% Selfmade. Keine echten Passwörter
oder Schlüssel in Dateien teilen, die weitergegeben werden.

## 1. MariaDB
1. MariaDB 10.9+ installieren.
2. Datenbank `eisenach_rp` anlegen (Zeichensatz `utf8mb4`).
3. Eigenen Datenbank-Benutzer nur für `eisenach_rp` anlegen, Passwort selbst
   wählen und nur lokal eintragen.
4. Nur **eine** SQL importieren: `sql/eisenach_rp_komplett.sql`.
   Der Import ist idempotent angelegt (erneutes Importieren bei Updates ist
   vorgesehen), trotzdem vorher immer ein Backup machen (siehe unten).

## 2. txAdmin + QBox
1. txAdmin einrichten, eigenen Cfx.re-Schlüssel selbst eintragen
   (niemals in Chat/Dateien teilen).
2. QBox-Rezept ausführen (Framework-Abhängigkeiten: `oxmysql`, `ox_lib`,
   `qbx_core`, `ox_inventory`, optional `ox_target`, `pma-voice`,
   `illenium-appearance`, `qbx_multicharacter` – ohne sie laufen
   [E]-Fallbacks/Befehle weiter).
3. Kategorie-Ordner aus `resources/` in den Server kopieren
   (`[core]`, `[fraktionen]`, `[jobs]`, `[spieler]`, `[wirtschaft]`,
   `[immobilien]`, `[crime]`, `[fahrzeuge]`, `[maps]`).
4. `snippets/`-Datenlisten wie in der README beschrieben in
   qbx_core/ox_inventory einfügen; Item-Bilder optional nach
   `ox_inventory/web/images/` kopieren.

## 3. Konfiguration
1. In `config/custom.cfg` nur Platzhalter ersetzen:
   Datenbank-Verbindung (`BENUTZER:PASSWORT`) und eigene `license`-ID
   als Owner. Weitere Teammitglieder als Mod/Support auskommentiert ergänzen.
2. Am Ende der `server.cfg`: `exec config/custom.cfg`.
3. Start-Reihenfolge in `custom.cfg` nicht ändern
   (`datenbank` lädt alle Spieldaten aus SQL).

## 4. Erster Start + Live-Test
1. Server starten, Konsole auf rote Fehler der Eisenach-Resources prüfen.
2. Im Spiel als Owner: `/systemcheck` (Datenbank-Diagnose),
   `/dbstatus`, danach `/livetest` Schritt für Schritt abarbeiten und mit
   `/livetest fertig STEP_KEY` abhaken.
3. Werte (Preise, Orte, Items, Settings) in SQL ändern, `/dbreload`,
   kein Neustart nötig.

## 5. Backup vor jedem Update
1. MariaDB-Dump der Datenbank `eisenach_rp` sichern (`mysqldump`),
   dazu `resources/` und `config/custom.cfg` (ohne Passwörter weitergeben).
2. Dann neue eine SQL importieren, Server neu starten, `/systemcheck`.
3. `/backupinfo` im Spiel zeigt die Kurzfassung.

Fehler? Siehe [FEHLERBEHEBUNG.md](FEHLERBEHEBUNG.md), offene Punkte
[TODO.md](TODO.md), Prinzipien [MANIFEST.md](MANIFEST.md).
