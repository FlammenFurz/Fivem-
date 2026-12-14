# Eisenach RP – Fehlerbehebung

Erste Schritte immer: Serverkonsole lesen, `/dbstatus`, `/systemcheck`,
dann gezielt unten nachsehen. Keine Passwörter/Schlüssel in Screenshots
oder Logs teilen.

| Symptom | Prüfen |
|---|---|
| Resource startet nicht | Ordnername = `name` in `fxmanifest.lua`, `ensure`-Zeile in `config/custom.cfg`, Abhängigkeiten (`ox_lib`, `oxmysql`, `qbx_core`, `datenbank`) vorher gestartet |
| `[datenbank]` lädt nichts | `mysql_connection_string` in `custom.cfg` (Platzhalter ersetzt?), MariaDB läuft, eine SQL `sql/eisenach_rp_komplett.sql` importiert, DB-Benutzer hat Rechte nur auf `eisenach_rp` |
| Items ohne Bild | `rp_items.image` = Dateiname in `resources/[core]/items/html/images/`, optional Bilder nach `ox_inventory/web/images/` kopiert, `/items` (F6) prüfen |
| Befehl geht nicht / keine Rechte | ACE-Rolle in `custom.cfg` (`eisenach.owner/admin/mod/support`), eigene `license`-ID korrekt, Server nach Änderung neu gestartet |
| Handy öffnet nicht | Taste I (ESC schließt), `key_handy` in `rp_settings`, danach `/dbreload`; ohne SIM nur Notruf 110/112 |
| 110/112 klingelt nicht | Polizei/Rettung im Dienst, Leitstelle übernommen, Stadt (Eisenach/Gotha) und Stelle im Einsatz prüfen, `/zeugen` für NPC-Meldungen |
| E57-Sirene fehlt | Nur Feuerwehr-Alarm (112 Feuer) löst E57 aus, Rettung bekommt nur Divera-Melder, Polizei Dispatch/Funk; `/probealarm` nur Feuerwehr-Leitung/Admin |
| Haus nicht kaufbar | `/haeuserliste` bzw. `/haeuserliste gotha`, genug Geld/Schufa für Finanzierung, `/hauskauf` für Anfrage-Häuser |
| Job nicht im Jobcenter | Staatliche Fraktionen nur per `/fraktion` (Bewerbung/Einladung), Jobcenter nur normale Jobs, `rp_jobs.join_type` prüfen |
| Werte ändern wirken nicht | In SQL ändern (nicht config.lua), `/dbreload` ausführen, Cache der `datenbank`-Resource beachten |
| Nach Update Fehler | Backup zurückspielen oder eine SQL erneut importieren, `/systemcheck`, Migration in `rp_migrations` prüfen (`/dbstatus`) |

Live-Test-Checkliste im Spiel: `/livetest`, abhaken mit
`/livetest fertig STEP_KEY` (Admin+), zurücksetzen nur Owner.
