# Eisenach RP (SQL) – Checkliste

## Installation
- [ ] MariaDB 10.9+ installiert, Datenbank `eisenach_rp` + Benutzer angelegt
- [ ] `sql/01_grund.sql` importiert (53 Tabellen)
- [ ] `sql/02_seed.sql` importiert (Jobs, 64 Häuser, Fahrzeuge, Shops)
- [ ] `sql/03_vertiefung.sql` und `sql/04_items_datenbank.sql` importiert (77 Tabellen, 48 Items mit Bildern)
- [ ] txAdmin eingerichtet, eigener Cfx.re-Schlüssel eingetragen (nicht im Chat!)
- [ ] QBox-Rezept ausgeführt (ox_lib, oxmysql, ox_inventory, qbx_core)
- [ ] `resources/[custom]/eisenach_*` in den Server kopiert
- [ ] `config/custom.cfg`: Datenbank-Verbindung + eigene license-ID eingetragen
- [ ] `exec config/custom.cfg` am Ende der server.cfg
- [ ] Job-Snippet in qbx_core eingefügt, Item-Snippet in ox_inventory eingefügt
- [ ] Server startet ohne Fehler in der Konsole

## Test im Spiel (Stufe für Stufe)
- [ ] Stufe 2: Login, HUD, `/hilfe`, `/konto`
- [ ] Stufe 3: Shop, Bank, SMS, Fahrschule, `/skills`
- [ ] Stufe 4: Arbeitsagentur, `/dienst`, `/arbeit`, Gehalt
- [ ] Stufe 5: `/admin`, Ban/Warn/Report, Whitelist
- [ ] Stufe 6: Autohaus, Garage, `/haeuserliste`, Hauskauf, `/hauskauf`
- [ ] Stufe 7: `/leitstelle uebernehmen`, `/110` Anruf, MDT, Haft/Kaution
- [ ] Stufe 8: Firma, Pacht, Marktplatz, Weihnachtsmarkt, Haustier, Crafting

## Sicherheit
- [ ] Keine echten Passwörter/Keys in Dateien, die geteilt werden
- [ ] Nur eigene license-ID als Admin eingetragen
- [ ] Datenbank-Benutzer hat nur Rechte auf `eisenach_rp`
- [ ] Regelmäßiges SQL-Backup einplanen (mysqldump)


## v2-Checks

- [ ] `/adminrolle` zeigt Owner; Support kann Reports sehen, aber kein Geld geben; Mod kann kicken, aber nicht bannen
- [ ] Report mit Priorität: `/report dringend Hilfe`, `/reportuebernehmen ID`, `/closereport ID`
- [ ] Haus: `/hausbetreten`, `/hauslager einlagern`, `/kleiderschrank`, `/moebel katalog`, `/hausverlassen`
- [ ] Firma: `/lieferkette katalog`, bestellen, nach Lieferzeit `/lieferkette abholen`, Lager/Preis/Verkauf/Buchungen prüfen
- [ ] Tagesaufgaben: Fortschritt durch Arbeit/Lieferung/Haus, `/tagesaufgaben abholen`, `/erfolge` mit Punkten
- [ ] Handy: Klingel-Anzeige, Annehmen/Ablehnen/Auflegen, Timeout, `/handy` mit verpassten Anrufen

## v3-Checks (alles per Datenbank)

- [ ] Konsole zeigt `[eisenach_db] Spieldaten aus SQL geladen: 48 Items ...`
- [ ] `/items` (F6): alle Items mit Bild, Name, Beschreibung, Gewicht, Preis; Suche + Kategorien gehen
- [ ] `/iteminfo wasser` zeigt nur das Wasser-Item mit Bild
- [ ] Wert in `rp_settings` ändern (z. B. `fuel_price_per_liter`), `/dbreload`, Tankpreis wirkt ohne Neustart
- [ ] Item-Preis in `rp_items` ändern, `/dbreload`, `/items` zeigt neuen Preis
- [ ] Item-Bilder für ox_inventory nach `ox_inventory/web/images/` kopiert (optional)
