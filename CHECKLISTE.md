# Eisenach RP (SQL) – Checkliste

## Installation
- [ ] MariaDB 10.9+ installiert, Datenbank `eisenach_rp` + Benutzer angelegt
- [ ] `sql/01_grund.sql` importiert (53 Tabellen)
- [ ] `sql/02_seed.sql` importiert (Jobs, 64 Häuser, Fahrzeuge, Shops)
- [ ] `sql/03_vertiefung.sql`, `sql/04_items_datenbank.sql`, `sql/05_opel_produktion.sql` und `sql/06_gotha.sql` importiert (87 Tabellen, 50 Items mit Bildern, 7 Opel-Stationen, 2 Städte, 88 Häuser)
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
- [ ] Stufe 4: Jobcenter `/jobcenter`, Fraktion `/fraktion`, `/dienst`, `/arbeit`, Gehalt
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

## v4-Checks (Opel-Produktion, Fahrzeuge, MDT)

- [ ] Opel-Job annehmen, `/dienst` am Opel-Werk, `/opel` zeigt 7 Stationen + Schichtziel
- [ ] Stationen der Reihe nach mit [E] abarbeiten; falsche Reihenfolge wird abgelehnt
- [ ] Motor/Lack erst ab Facharbeiter, Endkontrolle erst ab Schichtleiter
- [ ] Auslieferung: fertiges Fahrzeug selbst auf den Auslieferungsplatz fahren
- [ ] Ausschuss/Qualität, Schichtbonus bei Ziel, `/opelstatus` und `/schichtziel` stimmen
- [ ] Werksleiter sieht Schichtstände im `/opel`-Menü
- [ ] `/fahrzeugmenu`: Spitzname, Garagenwechsel, Service-Historie; `/einparken KENNZEICHEN`, `/werkstatt KENNZEICHEN`
- [ ] Polizei `/mdt` öffnet Menü: Bürger/Fahrzeug suchen, Bericht mit Priorität, Status ändern
- [ ] `/mdt notiz NAME TEXT`, `/mdt flag KENNZEICHEN gestohlen GRUND`, Flag erscheint in der Fahrzeugsuche


## v5-Checks (Gotha als zweite Stadt)

- [ ] Konsole zeigt `[eisenach_db] ... 50 Items, ... 2 Staedte, 6 Linien`
- [ ] `/stadt` zeigt Eisenach (Hauptstadt) + Gotha, `/gotha` nur Gothaer Orte; Wegpunkte gehen
- [ ] Gotha-Blips: Schloss Friedenstein, Hauptmarkt, Bahnhof, Polizeiinspektion, Helios Klinikum, Rathaus, Thüringerwaldbahn, Jobcenter, Autohaus/Werkstatt, Shops/Tankstelle
- [ ] Bus Eisenach Bahnhof → Gotha Bahnhof mit `/verbindung`: Fahrkarte vom Kiosk oder 12 Euro Bargeld, Ankunft in Gotha; Rückfahrt geht
- [ ] Taxi Eisenach ↔ Gotha und Thüringerwaldbahn Hauptmarkt ↔ Schloss Friedenstein gehen
- [ ] `/haeuserliste gotha` zeigt 24 kaufbare Häuser; Haus in Gotha kaufen, `/hauskauf` in Gotha sendet Anfrage mit Stadt Gotha
- [ ] Shops/Tankstelle/Sparkasse/Kleidung/Garagen/Autohaus/Werkstatt in Gotha nutzbar; Auto in Gotha gekauft steht in Garage Bahnhof Gotha
- [ ] Jobcenter Gotha vergibt Jobcenter-Jobs; Polizei/Rettung/Taxi/Bus/Mechaniker können in Gotha `/dienst` beginnen
- [ ] `/110` und `/112` in Gotha: Einsatz/Klingeln nennt Gotha + Polizeiinspektion/Helios Klinikum Gotha; in Eisenach weiterhin Eisenacher Stellen
- [ ] Linie/Preis in `rp_transport_routes` ändern, `/dbreload`, neuer Preis wirkt


## v6-Checks (Fraktionen, Jobcenter, Manifest, Selfmade)

- [ ] `MANIFEST.md` gelesen: Leitprinzipien + Ideen/Roadmap, 100% Selfmade
- [ ] `/jobcenter` zeigt nur Opel, Werkstatt, Müllabfuhr, Taxi, Bus, Paketdienst, Lieferfahrer, Tankstelle & Shop – keine Polizei/Rettung/Feuerwehr
- [ ] Jobcenter-Job direkt annehmen geht, Gehalt/Aufgabe im Menü stimmen
- [ ] `/fraktion` zeigt Polizei, Rettungsdienst, Feuerwehr, Gericht, Makler, Presse mit Gehalt/Mitgliedern
- [ ] Bewerbung mit Text senden; zu kurze Bewerbung wird abgelehnt; doppelte offene Bewerbung geht nicht
- [ ] Leitung sieht Bewerbung in `/fraktion`, nimmt an → Spieler startet im niedrigsten Rang; Ablehnung kommt beim Spieler an
- [ ] Leitung lädt per Menü oder `/fraktion einladen ID` ein; Einladung annehmen/ablehnen geht, abgelaufene Einladung nicht
- [ ] Fraktionsmitglied kann keinen Jobcenter-Job annehmen, erst `/kuendigen`
- [ ] Verlauf in `rp_faction_history` und Bewerbungen in `rp_faction_applications` prüfen
- [ ] Selfmade: nur `eisenach_*`-Resources + SQL + eigene Bilder/Logo im Paket; QBox/ox_lib/oxmysql/ox_inventory nur als Framework installiert
