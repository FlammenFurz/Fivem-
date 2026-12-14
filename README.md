# Eisenach RP – SQL-Neuaufbau v4

Von Grund auf neu gebaut, Stufe für Stufe. **Alle Spieldaten liegen in SQL-Tabellen**
(MariaDB + oxmysql) – keine JSON-Dateien mehr. Config-Dateien enthalten nur
Einstellungen, Preise und Orte. Das alte Paket (`fivem-qbox-server`) bleibt als
Backup/Referenz bestehen und wird nicht gebraucht.

**v4: Opel-Produktionskette** – 7 Stationen in SQL (Teile holen, Karosserie,
Motor, Räder, Lack, Endkontrolle, Auslieferungsfahrt), Fortschritt/Qualität/
Ausschuss/Schichtbonus pro Spieler in der Datenbank, Menü mit `/opel`.
Dazu Fahrzeug-Menü (Spitzname, Garagenwechsel, Service-Historie, Werkstatt)
und MDT-Menü (Bürger-/Fahrzeugsuche, Berichte mit Priorität/Status, Notizen,
Fahrzeug-Fahndungsflags).

**v3: ALLES per Datenbank** – alle 48 Items mit Bildern in `rp_items`, dazu Einstellungen, Orte/Blips, Texte, Ankündigungen und Kataloge in SQL; Config-Dateien enthalten nur noch Technik. Werte in SQL ändern + `/dbreload`.

**v2:** betretbare Häuser mit Lager/Kleiderschrank/Möbeln, Firmen-Lieferkette, Admin-Rollen Owner/Admin/Mod/Support, sechs Tagesaufgaben mit Abholung und Erfolgspunkten, bessere Handy-Anruf-Anzeige, Transaktions-/Race-Härtung.

## Aufbau in Stufen

| Stufe | Inhalt | Resource / Datei |
|---|---|---|
| 1 Grund | Projektstruktur, SQL-Schema (63 Tabellen), Seed-Daten, Migrationen | `sql/01_grund.sql`, `sql/02_seed.sql`, `sql/03_vertiefung.sql`, `sql/04_items_datenbank.sql`, `sql/05_opel_produktion.sql`, `config/custom.cfg` |
| 2 Core | Login/Charakter/Konto in SQL, Bedürfnisse, HUD, Regeln/Hilfe, Eisenach-Orte, Loadscreen + Logo | `eisenach_core`, `eisenach_loadscreen` |
| 3 Spieler | Handy (Nummer/Kontakte/SMS), Bank/ATM, Shops/Tankstelle, Fahrschule/TÜV, Kleidung/Outfits, Skills/Zweitjob | `eisenach_player` |
| 4 Jobs | 11 Jobs + Richter/Presse/Makler, Dienst, Ränge, Gehälter, Aufgaben, Boss-Menü, Bußgeld, Heilen, Opel-Produktionskette mit 7 Stationen | `eisenach_jobs` |
| 5 Admin | Rollen Owner/Admin/Mod/Support, Teleport/NoClip/Heal/Revive, Geldlimits, Kick/Ban/Warn (SQL), Jail, Reports mit Priorität, Admin-Notizen, Whitelist, Logging | `eisenach_admin` |
| 6 Fahrzeuge & Häuser | Autohaus/Garagen/Abschlepphof/Schlüssel/Verbrauch; **alle Häuser kaufbar** (64er-Katalog + `/hauskauf` an jedem Wohnhaus), Raten/Schlüssel/Weiterverkauf, Innenraum/Lager/Kleiderschrank/Möbel | `eisenach_vehicles`, `eisenach_housing` |
| 7 Behörden | Leitstelle 110/112 mit Handy-Anrufen an die Polizei, Leitstelle im Handy übernehmen/abgeben, Klingel-UI/Timeout/Besetzt-Schutz, Einsätze/Einheiten, MDT, Beweise/Gericht/Haft/Kaution | `eisenach_behoerden` |
| 9 Items & Datenbank | 48 Items mit SVG-Bildern (`/items`, F6), zentrale DB-Zentrale mit Cache und `/dbreload` | `eisenach_items`, `eisenach_db` |
| 8 Wirtschaft & Stadt | Firmen/Lieferkette/Buchungen, Pacht, Marktplatz, Kleinanzeigen/Stadtnews, Gastronomie, Weihnachtsmarkt, sechs Tagesaufgaben/Erfolgspunkte, Haustiere, Crafting | `eisenach_wirtschaft` |

## Installation Schritt für Schritt

1. **MariaDB installieren** (mindestens 10.9, empfohlen 12.3 LTS). Kein XAMPP, kein MySQL.
   Datenbank `eisenach_rp` und einen Benutzer anlegen.
2. **SQL importieren** – in dieser Reihenfolge:
   - `sql/01_grund.sql` (53 Grundtabellen)
   - `sql/02_seed.sql` (Jobs/Ränge, 64 Häuser, 15 Fahrzeuge, Shop-Items, Rezepte)
   - `sql/03_vertiefung.sql` (v2: 10 weitere Tabellen, Seeds und Indizes)
   - `sql/04_items_datenbank.sql` (v3: Items mit Bildern + alle Spieldaten-Tabellen)
   - `sql/05_opel_produktion.sql` (v4: Opel-Stationen/Fortschritt, MDT-Notizen/Flags, Service-Log; bei Update von v3 nur diese Datei)
   Import z. B. mit HeidiSQL/phpMyAdmin oder:
   `mysql -u BENUTZER -p eisenach_rp < sql/01_grund.sql`
3. **txAdmin + QBox-Rezept**: FXServer starten, txAdmin einrichten, eigenes
   Cfx.re-Lizenzkey von portal.cfx.re eintragen (niemals in den Chat schreiben),
   „Popular Recipes → QBox Framework“ ausführen, MariaDB-Daten eintragen.
4. **Dieses Paket kopieren**: Ordner `resources/[custom]/eisenach_*` in den
   Server-`resources`-Ordner, `config/custom.cfg` in den Serverdaten-Ordner.
5. **`config/custom.cfg` anpassen**:
   - `mysql_connection_string` mit eigenem Benutzer/Passwort/Datenbank füllen.
   - `identifier.license:PLATZHALTER` durch die eigene license-ID ersetzen (Owner). Mod/Support optional als eigene Gruppen.
   - Am Ende der `server.cfg`: `exec config/custom.cfg`
6. **Snippets einfügen**:
   - `snippets/qbx-jobs-snippet.lua` → in `qbx_core/shared/jobs.lua`
     (police/ambulance/mechanic ersetzen statt doppelt).
   - `snippets/ox-items-snippet.lua` → in `ox_inventory/data/items.lua`.
7. Server neu starten, Konsole auf Fehler prüfen, Test-Checkliste durchgehen.

## Architektur

- **Datenbank**: MariaDB über oxmysql (`MySQL.query.await` usw.). Jede Resource
  liest/schreibt nur ihre Tabellen. `rp_migrations` protokolliert Schema-Stände.
- **Geld**: Eigenes Konto/Bargeld in `rp_accounts`, jede Bewegung mit
  Transaktions-Log in `rp_transactions`. Abbuchungen sind serverseitig und
  atomar (`UPDATE ... WHERE balance >= Betrag`) – kein Minus, kein Dupen.
- **Sicherheit**: Alle Geld-/Item-/Job-/Admin-Aktionen werden serverseitig
  geprüft (Job, Dienst, Entfernung, Cooldowns, Limits). Admin-Befehle nur mit
  ACE-Rollen `eisenach.support/mod/admin/owner`, alles wird in `rp_admin_logs`/`rp_logs` geloggt; verweigerte Zugriffe in `rp_security_events`.
- **QBox**: Charakter/Job werden defensiv über qbx_core-Exports synchronisiert;
  die SQL-Tabellen sind die maßgebliche Quelle für Eisenach-RP-Daten.

## Tabellen-Übersicht (83)

Grund: `rp_migrations`, `rp_players`, `rp_characters`, `rp_accounts`,
`rp_transactions`, `rp_jobs`, `rp_job_grades`, `rp_player_jobs`,
`rp_vehicles_catalog`, `rp_player_vehicles`, `rp_vehicle_keys`, `rp_houses`,
`rp_house_keys`, `rp_house_payments`, `rp_house_requests`, `rp_companies`,
`rp_company_members`, `rp_company_stock`, `rp_inventory_extra`,
`rp_admin_bans`, `rp_admin_warns`, `rp_admin_logs`, `rp_reports`,
`rp_whitelist`, `rp_logs`
Spieler: `rp_needs`, `rp_licenses`, `rp_phone_contacts`, `rp_phone_messages`,
`rp_phone_calls`, `rp_outfits`, `rp_skills`, `rp_shop_items`
Behörden: `rp_dispatchers`, `rp_dispatch_calls`, `rp_dispatch_units`,
`rp_mdt_reports`, `rp_warrants`, `rp_evidence`, `rp_court_cases`, `rp_jail`,
`rp_fines`, `rp_tuev`
Wirtschaft/Stadt: `rp_market_listings`, `rp_classifieds`, `rp_news`,
`rp_job_offers`, `rp_daily_tasks`, `rp_achievements`, `rp_pets`,
`rp_crafting_recipes`, `rp_leases`, `rp_restaurant_orders`
v2: `rp_house_storage`, `rp_house_wardrobe`, `rp_furniture_catalog`,
`rp_house_furniture`, `rp_supply_catalog`, `rp_company_supply_orders`,
`rp_company_transactions`, `rp_admin_notes`, `rp_security_events`,
`rp_daily_task_defs`
v3 (alles per Datenbank): `rp_items`, `rp_settings`, `rp_locations`,
`rp_texts`, `rp_announcements`, `rp_job_tasks`, `rp_outfits_catalog`,
`rp_restaurant_menu`, `rp_leases_catalog`, `rp_agencies`,
`rp_admin_role_limits`, `rp_skills_catalog`, `rp_company_types`, `rp_fines_catalog`
v4 (Opel/Fahrzeuge/MDT): `rp_production_stations`, `rp_production_progress`,
`rp_production_log`, `rp_mdt_notes`, `rp_vehicle_flags`, `rp_vehicle_service_log`

## Wichtigste Befehle

Spieler: `/items /iteminfo /hilfe /regeln /hud /konto /einzahlen /abheben /ueberweisen /handy
/sms /posteingang /anrufen /110 /112 /essen /trinken /fahrschule /tuev
/lizenzen /outfit /skills /zweitjob /apps /orte`
Jobs: `/arbeitsagentur /dienst /arbeit /jobhilfe /kuendigen /bossmenu /opel /produktion /opelstatus /schichtziel
/einstellen /entlassen /rang /busgeld /bussgeldzahlen /heilen`
Admin: `/adminrolle /admin /adminhilfe /goto /bring /noclip /heal /revive /givemoney
/setjobadmin /kick /ban /unban /warn /jail /unjail /car /repair /weather
/time /announce /reports /reportuebernehmen /adminnotiz /whitelist /spielerinfo /serverstatus`, Spieler: `/report`
Fahrzeuge/Häuser: `/autohaus /fahrzeuge /fahrzeugmenu /einparken /werkstatt /tanken /abschlepphof /motor
/haeuserliste /hauskauf /hausanfragen /hausgenehmigen /haus /hausrate
/hausschluessel /hausverkauf /alarmanlage /hausbetreten /hausverlassen
/hauslager /kleiderschrank /moebel`
Behörden: `/leitstelle uebernehmen|abgeben /einsatz /annehmen /ablehnen
/auflegen /anrufe /mdt` (Menü; auch `/mdt buerger|fahrzeug|bericht|berichte|notiz|flag|fahndung`) `/haftbefehl /beweis /asservaten /anklage /urteil
/haft /kaution`
Wirtschaft: `/firma /lieferkette /auftrag /pacht /marktplatz /kleinanzeige /kleinanzeigen
/news /speisekarte /bestellen /trinkgeld /weihnachtsmarkt /marktstand
/tagesaufgaben /erfolge /haustier /crafting /wetter`

## Test-Checkliste je Stufe

- [ ] Stufe 1: SQL-Import ohne Fehler, 83 Tabellen, Seed sichtbar (64 Häuser, Möbel, Großhandel, 48 Items, 7 Opel-Stationen).
- [ ] Stufe 2: Login legt Spieler/Charakter/Konto/Bedürfnisse in SQL an, HUD zeigt Geld/Hunger.
- [ ] Stufe 3: Shop-Kauf, Einzahlung, SMS, Führerschein – Einträge in SQL prüfen.
- [ ] Stufe 4: Job annehmen, Dienst am Arbeitsort, Aufgabe, Gehalt nach 15 Min.
- [ ] Stufe 5: Admin-Befehle nur mit ACE, Ban/Warn/Report in SQL.
- [ ] Stufe 6: Fahrzeug kaufen/ausparken, Haus kaufen (Anzahlung + Raten), `/hauskauf` an freiem Haus.
- [ ] Stufe 7: Polizei `/leitstelle uebernehmen`, Bürger `/110`, Anruf kommt an, `/annehmen`, Einsatz annehmen.
- [ ] Stufe 8: Firma gründen, Pacht, Marktplatz-Kauf, Weihnachtsmarkt, Haustier, Crafting.
- [ ] Stufe 9: `/items` zeigt alle 48 Items mit Bildern, Suche/Kategorien gehen; Wert in `rp_settings` ändern, `/dbreload`, Änderung wirkt.
- [ ] Stufe 10 (v4): Opel-Job + `/dienst` am Werk, `/opel` zeigt 7 Stationen, Kette der Reihe nach, Auslieferungsfahrt, Schichtbonus; `/fahrzeugmenu`, `/mdt` Menü.

## Ehrliche Grenzen

- Kein Live-Test ohne Daniels Host/Cfx.re-Schlüssel und MariaDB – Syntax- und
  Strukturprüfung ist erfolgt, der echte Login-Test steht aus.
- Häuser sind Kaufpunkte/Adressen auf der GTA-Karte (Eisenach-Thema). Der
  betretbare Innenraum ist generisch mit Routing-Bucket je Haus, kein MLO.
- Handy-Anrufe steuern Klingeln/Annehmen/Auflegen; die Sprache läuft über den
  FiveM-Voice-Chat.
- Orte sind thematisch auf Los Santos platziert, keine echte Eisenach-Karte.
- Nur eigenständig programmiert; Vorbilder großer Server nur als Funktions-Ideen,
  kein fremder Code kopiert. QBox/ox_lib/oxmysql/ox_inventory kommen aus dem
  offiziellen txAdmin-Rezept.


## Update auf v2

1. Server stoppen und Datenbank sichern.
2. Nur `sql/03_vertiefung.sql` importieren (10 neue Tabellen, neue Spalten/Indizes, Seeds für Möbel, Großhandel und Tagesaufgaben).
3. `resources/[custom]/`, `config/custom.cfg`, README und Checkliste durch die v2-Dateien ersetzen.
4. In `config/custom.cfg` die eigene Lizenz als `group.owner` eintragen; Mod/Support bei Bedarf ergänzen.
5. Server starten und `/adminrolle`, `/hausbetreten`, `/lieferkette katalog`, `/tagesaufgaben` und einen 110-Testanruf prüfen.

## Alles per Datenbank – so änderst du Werte

Alle Spieldaten stehen in SQL, in den Config-Dateien nur noch Technik.
Nach einer Änderung in der Datenbank im Spiel `/dbreload` eingeben
(Admin) oder Server neu starten – kein Code muss angefasst werden.

| Was | Tabelle | Beispiel |
|---|---|---|
| Items (Name, Beschreibung, Kategorie, Gewicht, Preise, Bild) | `rp_items` | `UPDATE rp_items SET price=1.50 WHERE item_key='wasser';` |
| Einstellungen (Startgeld, Hunger-/Durst-Raten, Tank-/Reparaturpreis, Bußgeld-Grenzen, Admin-Limits, Haus-Prozente, Gebühren) | `rp_settings` | `UPDATE rp_settings SET value='3' WHERE setting_key='hunger_loss';` |
| Orte/Blips (Shops, Banken, Garagen, Spawn, Jail, Innenraum) | `rp_locations` | `UPDATE rp_locations SET x=-1000 WHERE loc_key='spawn';` |
| Regeln/Hilfetexte | `rp_texts` | `UPDATE rp_texts SET body='...' WHERE text_key='regeln';` |
| Ankündigungen | `rp_announcements` | Zeile einfügen/ändern, `active=0` zum Abschalten |
| Job-Gehälter/Ränge | `rp_jobs`, `rp_job_grades` | `salary_hour` ändern |
| Job-Aufgaben/Belohnungen | `rp_job_tasks` | `reward` ändern |
| Shop-Sortiment/Preise/Bestand | `rp_shop_items` (+ Name/Bild aus `rp_items`) | `price`/`stock` ändern |
| Fahrzeug-/Häuserkatalog | `rp_vehicles_catalog`, `rp_houses` | Preise/Adressen ändern |
| Rezepte | `rp_crafting_recipes` | Zutaten als `item:anzahl,item:anzahl` |
| Tagesaufgaben | `rp_daily_task_defs` | Ziel/Belohnung ändern |
| Outfits, Speisekarte, Pacht, Skills, Firmentypen | `rp_outfits_catalog`, `rp_restaurant_menu`, `rp_leases_catalog`, `rp_skills_catalog`, `rp_company_types` | Preise/Mieten ändern |
| Notruf-Nummern/Behörden, Admin-Geldlimits, Bußgeld-Katalog | `rp_agencies`, `rp_admin_role_limits`, `rp_fines_catalog` | Werte ändern |
| Möbel, Großhandel | `rp_furniture_catalog`, `rp_supply_catalog` | Preise ändern |
| Opel-Stationen (Reihenfolge, Ort, Rang, Dauer, Belohnung, XP, Ausschuss) | `rp_production_stations` | `reward`/`min_grade`/`duration_sec` ändern, `/dbreload` |
| Opel Schichtziel/Bonus, Qualitätsbonus, Fahrzeug-Modell | `rp_settings` (`opel_*`) | `UPDATE rp_settings SET value='4' WHERE setting_key='opel_shift_goal_vehicles';` |
| Opel-Fortschritt/Qualität/Schichtstände | `rp_production_progress`, `rp_production_log` | nur Anzeige/Auswertung |
| MDT-Notizen, Fahrzeug-Fahndungen, Service-Historie | `rp_mdt_notes`, `rp_vehicle_flags`, `rp_vehicle_service_log` | über `/mdt` bzw. `/fahrzeugmenu` |

Neues Item anlegen: Zeile in `rp_items` einfügen, Bild als
`resources/[custom]/eisenach_items/html/images/<item_key>.svg` ablegen
(Pfad in `rp_items.image` eintragen), `/dbreload`. Für ox_inventory
zusätzlich Eintrag aus `snippets/ox-items-snippet.lua` übernehmen und
das SVG nach `ox_inventory/web/images/<item_key>.svg` kopieren –
ox_inventory zeigt dann dasselbe Bild im Inventar. Das Snippet wird
aus `rp_items` abgeleitet; maßgeblich ist immer die Datenbank.

## Update auf v3

1. Server stoppen, Datenbank sichern.
2. Nur `sql/04_items_datenbank.sql` importieren (14 neue Tabellen,
   48 Items mit Bildpfaden, alle Einstellungen/Orte/Texte/Kataloge).
3. `resources/[custom]/` (neu: `eisenach_db`, `eisenach_items` mit
   48 Item-Bildern), `config/custom.cfg`, README, Checkliste ersetzen.
4. Server starten, Konsole: `[eisenach_db] Spieldaten aus SQL geladen`.
5. Im Spiel `/items` (oder F6) prüfen, danach `/dbreload` testen.


## Opel-Werk: So läuft die Produktionskette

1. Job **Opel-Werk Eisenach** an der Arbeitsagentur annehmen, am Werk `/dienst`.
2. `/opel` öffnet das Produktions-Menü: alle 7 Stationen mit Reihenfolge,
   Dauer, Belohnung und Mindest-Rang; die nächste Station bekommt einen
   Wegpunkt. An der Station mit **[E]** oder im Menü starten.
3. Stationen der Reihe nach: **Teile aus Lager holen → Karosserie montieren →
   Motor einbauen (ab Facharbeiter) → Räder montieren → Lackierung prüfen
   (ab Facharbeiter) → Endkontrolle (ab Schichtleiter) → fertiges Fahrzeug
   selbst auf den Auslieferungsplatz fahren.**
4. Jede Station gibt Geld aufs Konto und Handwerk-XP (Auslieferung: Fahren-XP).
   Qualität wird gewürfelt; bei **Ausschuss** gibt es nur die halbe Belohnung
   (Prozent in `rp_settings`). Höherer Rang senkt die Ausschuss-Chance.
5. Pro fertigem Fahrzeug zählt die Schicht; bei **3 Fahrzeugen** (einstellbar)
   gibt es den **Schichtbonus**. Liegt die Durchschnittsqualität hoch genug,
   gibt es zusätzlich einen **Qualitätsbonus** pro Fahrzeug.
6. `/opelstatus` zeigt nächste Station und Zähler, `/schichtziel` Ziel/Bonus.
   Der **Werksleiter** sieht im `/opel`-Menü und bei `/schichtziel` die
   Schichtstände aller Mitarbeiter.

## Update auf v4

1. Server stoppen, Datenbank sichern.
2. Nur `sql/05_opel_produktion.sql` importieren (6 neue Tabellen, 83 gesamt,
   7 Opel-Stationen, neue Einstellungen/Texte).
3. `resources/[custom]/`, `config/custom.cfg`, README, Checkliste ersetzen.
4. Server starten, Opel-Job testen: `/dienst` am Werk, `/opel`, erste Station.
5. `/fahrzeugmenu` und als Polizei `/mdt` (Menü) prüfen.
