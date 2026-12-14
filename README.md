# Eisenach RP – SQL-Neuaufbau (v1)

Von Grund auf neu gebaut, Stufe für Stufe. **Alle Spieldaten liegen in SQL-Tabellen**
(MariaDB + oxmysql) – keine JSON-Dateien mehr. Config-Dateien enthalten nur
Einstellungen, Preise und Orte. Das alte Paket (`fivem-qbox-server`) bleibt als
Backup/Referenz bestehen und wird nicht gebraucht.

## Aufbau in Stufen

| Stufe | Inhalt | Resource / Datei |
|---|---|---|
| 1 Grund | Projektstruktur, SQL-Schema (53 Tabellen), Seed-Daten, Migrationen | `sql/01_grund.sql`, `sql/02_seed.sql`, `config/custom.cfg` |
| 2 Core | Login/Charakter/Konto in SQL, Bedürfnisse, HUD, Regeln/Hilfe, Eisenach-Orte, Loadscreen + Logo | `eisenach_core`, `eisenach_loadscreen` |
| 3 Spieler | Handy (Nummer/Kontakte/SMS), Bank/ATM, Shops/Tankstelle, Fahrschule/TÜV, Kleidung/Outfits, Skills/Zweitjob | `eisenach_player` |
| 4 Jobs | 11 Jobs + Richter/Presse/Makler, Dienst, Ränge, Gehälter, Aufgaben, Boss-Menü, Bußgeld, Heilen | `eisenach_jobs` |
| 5 Admin | Menü, Teleport/NoClip/Heal/Revive, Geld/Job, Kick/Ban/Warn (SQL), Jail, Reports, Whitelist, Logging | `eisenach_admin` |
| 6 Fahrzeuge & Häuser | Autohaus/Garagen/Abschlepphof/Schlüssel/Verbrauch; **alle Häuser kaufbar** (64er-Katalog + `/hauskauf` an jedem Wohnhaus), Raten/Schlüssel/Weiterverkauf | `eisenach_vehicles`, `eisenach_housing` |
| 7 Behörden | Leitstelle 110/112 mit Handy-Anrufen an die Polizei, Leitstelle im Handy übernehmen/abgeben, Einsätze/Einheiten, MDT, Beweise/Gericht/Haft/Kaution | `eisenach_behoerden` |
| 8 Wirtschaft & Stadt | Firmen/Aufträge, Pacht, Marktplatz, Kleinanzeigen/Stadtnews, Gastronomie, Weihnachtsmarkt, Tagesaufgaben/Erfolge, Haustiere, Crafting | `eisenach_wirtschaft` |

## Installation Schritt für Schritt

1. **MariaDB installieren** (mindestens 10.9, empfohlen 12.3 LTS). Kein XAMPP, kein MySQL.
   Datenbank `eisenach_rp` und einen Benutzer anlegen.
2. **SQL importieren** – in dieser Reihenfolge:
   - `sql/01_grund.sql` (53 Tabellen)
   - `sql/02_seed.sql` (Jobs/Ränge, 64 Häuser, 15 Fahrzeuge, Shop-Items, Rezepte)
   Import z. B. mit HeidiSQL/phpMyAdmin oder:
   `mysql -u BENUTZER -p eisenach_rp < sql/01_grund.sql`
3. **txAdmin + QBox-Rezept**: FXServer starten, txAdmin einrichten, eigenes
   Cfx.re-Lizenzkey von portal.cfx.re eintragen (niemals in den Chat schreiben),
   „Popular Recipes → QBox Framework“ ausführen, MariaDB-Daten eintragen.
4. **Dieses Paket kopieren**: Ordner `resources/[custom]/eisenach_*` in den
   Server-`resources`-Ordner, `config/custom.cfg` in den Serverdaten-Ordner.
5. **`config/custom.cfg` anpassen**:
   - `mysql_connection_string` mit eigenem Benutzer/Passwort/Datenbank füllen.
   - `identifier.license:PLATZHALTER` durch die eigene license-ID ersetzen (Admin).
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
  ACE-Recht `eisenach.admin`, alles wird in `rp_admin_logs`/`rp_logs` geloggt.
- **QBox**: Charakter/Job werden defensiv über qbx_core-Exports synchronisiert;
  die SQL-Tabellen sind die maßgebliche Quelle für Eisenach-RP-Daten.

## Tabellen-Übersicht (53)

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

## Wichtigste Befehle

Spieler: `/hilfe /regeln /hud /konto /einzahlen /abheben /ueberweisen /handy
/sms /posteingang /anrufen /110 /112 /essen /trinken /fahrschule /tuev
/lizenzen /outfit /skills /zweitjob /apps`
Jobs: `/arbeitsagentur /dienst /arbeit /jobhilfe /kuendigen /bossmenu
/einstellen /entlassen /rang /busgeld /bussgeldzahlen /heilen`
Admin: `/admin /adminhilfe /goto /bring /noclip /heal /revive /givemoney
/setjobadmin /kick /ban /unban /warn /jail /unjail /car /repair /weather
/time /announce /reports /whitelist /spielerinfo /serverstatus`, Spieler: `/report`
Fahrzeuge/Häuser: `/autohaus /fahrzeuge /tanken /abschlepphof /motor
/haeuserliste /hauskauf /hausanfragen /hausgenehmigen /haus /hausrate
/hausschluessel /hausverkauf /alarmanlage`
Behörden: `/leitstelle uebernehmen|abgeben /einsatz /annehmen /ablehnen
/auflegen /anrufe /mdt /haftbefehl /beweis /asservaten /anklage /urteil
/haft /kaution`
Wirtschaft: `/firma /auftrag /pacht /marktplatz /kleinanzeige /kleinanzeigen
/news /speisekarte /bestellen /trinkgeld /weihnachtsmarkt /marktstand
/tagesaufgaben /erfolge /haustier /crafting /wetter`

## Test-Checkliste je Stufe

- [ ] Stufe 1: SQL-Import ohne Fehler, 53 Tabellen, Seed sichtbar (64 Häuser).
- [ ] Stufe 2: Login legt Spieler/Charakter/Konto/Bedürfnisse in SQL an, HUD zeigt Geld/Hunger.
- [ ] Stufe 3: Shop-Kauf, Einzahlung, SMS, Führerschein – Einträge in SQL prüfen.
- [ ] Stufe 4: Job annehmen, Dienst am Arbeitsort, Aufgabe, Gehalt nach 15 Min.
- [ ] Stufe 5: Admin-Befehle nur mit ACE, Ban/Warn/Report in SQL.
- [ ] Stufe 6: Fahrzeug kaufen/ausparken, Haus kaufen (Anzahlung + Raten), `/hauskauf` an freiem Haus.
- [ ] Stufe 7: Polizei `/leitstelle uebernehmen`, Bürger `/110`, Anruf kommt an, `/annehmen`, Einsatz annehmen.
- [ ] Stufe 8: Firma gründen, Pacht, Marktplatz-Kauf, Weihnachtsmarkt, Haustier, Crafting.

## Ehrliche Grenzen

- Kein Live-Test ohne Daniels Host/Cfx.re-Schlüssel und MariaDB – Syntax- und
  Strukturprüfung ist erfolgt, der echte Login-Test steht aus.
- Häuser sind Kaufpunkte/Adressen auf der GTA-Karte (Eisenach-Thema), keine
  echten Innenräume ohne MLO-Map.
- Handy-Anrufe steuern Klingeln/Annehmen/Auflegen; die Sprache läuft über den
  FiveM-Voice-Chat.
- Orte sind thematisch auf Los Santos platziert, keine echte Eisenach-Karte.
- Nur eigenständig programmiert; Vorbilder großer Server nur als Funktions-Ideen,
  kein fremder Code kopiert. QBox/ox_lib/oxmysql/ox_inventory kommen aus dem
  offiziellen txAdmin-Rezept.
