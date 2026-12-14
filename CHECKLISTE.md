# Eisenach RP (SQL) – Checkliste

## Installation
- [ ] MariaDB 10.9+ installiert, Datenbank `eisenach_rp` + Benutzer angelegt
- [ ] Nur eine SQL importiert: `sql/eisenach_rp_komplett.sql` (154 Tabellen, 15 Jobs, 120 Häuser, 107 Items mit Bildern)
- [ ] txAdmin eingerichtet, eigener Cfx.re-Schlüssel eingetragen (nicht im Chat!)
- [ ] QBox-Rezept ausgeführt (ox_lib, oxmysql, ox_inventory, qbx_core)
- [ ] Kategorie-Ordner aus `resources/` in den Server kopiert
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

- [ ] Konsole zeigt `[datenbank] Spieldaten aus SQL geladen: 48 Items ...`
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

- [ ] Konsole zeigt `[datenbank] ... 50 Items, ... 2 Staedte, 6 Linien`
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
- [ ] Selfmade: nur eigene Resources aus den Kategorie-Ordnern + SQL + eigene Bilder/Logo im Paket; QBox/ox_lib/oxmysql/ox_inventory nur als Framework installiert


## v6-Checks (Design, Handy-Modelle, SIM-Anbieter)

- [ ] HUD klein oben rechts (Bargeld/Konto/Job, schmale Balken), `/hud`/F9 blendet aus
- [ ] Handy nur auf Aufruf: Taste I öffnet, I/ESC schließt; Modell, Farbe, Akku, SIM, Guthaben/Daten sichtbar
- [ ] Charakter nur auf Aufruf: F5/`/charakter` mit Job, Geld, Handy-Modell und SIM; Inventar F2/`/inventar`
- [ ] Handyladen `/handyladen`: Nokia G42, Samsung Galaxy A55/S24, Motorola Edge 50, Xiaomi 14, Pixel 9, Huawei Pura 70, OnePlus 12, iPhone 15/16 mit Preisen/Bildern
- [ ] Handy kaufen (Bank/Bargeld), altes wird angerechnet, Anzeige im Handy/Charakter stimmt, UI-Farbe passt zum Modell
- [ ] SIM-Anbieter: Telekom, Vodafone, O2, 1&1, Aldi Talk, Lidl Connect, Congstar, Blau, Simyo, Freenet mit Prepaid/Vertrag, Vorwahl und Empfang
- [ ] SIM kaufen gibt eigene Rufnummer; Anbieterwechsel mit Rufnummernmitnahme geht, neue Nummer geht auch
- [ ] Ohne SIM: Anruf/SMS abgelehnt, Notruf 110/112 geht; Prepaid ohne Guthaben: ausgehend nein, eingehend ja; Aufladen 10/20/50 geht
- [ ] Vertrag: monatliche Abbuchung vom Konto, bei fehlendem Geld Sperrung; `/sim kuendigen` zum Laufzeitende
- [ ] Klingelton: eingehender Anruf spielt den Ton des eigenen Modells; Lautstärke/Stumm in `rp_settings`
- [ ] Tasten in `rp_settings` ändern (`key_handy` usw.), `/dbreload`, neue Taste wirkt

## v6 Bezahlen / Schulden / Schufa
- [ ] Eine SQL `sql/eisenach_rp_komplett.sql` importiert (102 Tabellen, 64 Items inkl. EC-/Kreditkarten/Gutschein mit Bildern).
- [ ] `/eckarte beantragen PIN` bei Sparkasse: Karte + Item, Kontaktlos/Tageslimit, 3x falsche PIN sperrt.
- [ ] Shop-Kauf mit jeder Methode: Bargeld, EC (PIN über 50 €), SEPA, PayPal, Klarna Rechnung/Raten, Visa, Mastercard, NFC, Gutschein.
- [ ] `/paypal eroeffnen` + aufladen; `/klarna eroeffnen` Rahmen nach Score; Ablehnung unter Mindest-Score.
- [ ] `/kredit` Warnung mit Gesamtkosten, Auszahlung, Rate in `/schulden`, `/schulden zahlen ID` verbessert Score.
- [ ] Mahnung Stufe 1-3, Inkasso, Pfändung bis 1.500 € Grenze; Handyvertrag unter Score 550 abgelehnt (nur Prepaid).


## v7-Checks (Aktivitäten, Crime, NPC-Zeugen)
- [ ] Eine SQL `sql/eisenach_rp_komplett.sql` importiert (124 Tabellen, 104 Items mit Bildern, 37 Aktivitäten in `rp_activities`).
- [ ] `/aktivitaeten` zeigt Crime + Neutral mit Wegpunkten; am Ort [E] öffnet das Menü.
- [ ] Bankraub Eisenach: ohne 2 Polizei im Dienst abgelehnt; mit Team/Tresor-Minispiel Beute markiertes Geld, Alarm 110, Fahndung, `/geldwaesche` zahlt nach Gebühr.
- [ ] Bankraub/Juwelenraub Gotha: Meldung an Polizeiinspektion Gotha; Juwelen-Beute beim `/hehler` mit Abschlag verkaufen.
- [ ] Tankstelle/Shop, Geldtransporter, Autodiebstahl, Einbruch, Drogenlabor/-verkauf, Schwarzmarkt, Rennen, Schmuggel, Bestechung, Gefängnisausbruch starten nur mit Mindest-Polizei/Item/Cooldown.
- [ ] NPC-Zeuge: Schüsse/Schlägerei/Unfall lösen verzögert 110/112 aus; Dispatch zeigt Quelle „NPC-Zeuge“, `/zeugen` listet Meldungen, Maske macht Beschreibung grober, nachts weniger Zeugen, kein Spam am selben Ort.
- [ ] Polizei: `/spuren` + `/spuren sammeln` erzeugt Beweis/MDT; `/festnehmen ID GRUND` gibt Haft/Kaution/Gericht/Bußgeld oder Schulden + Schufa-Minus.
- [ ] Neutral: Angeln/Jagen/Bergbau/Holz/Farming/Schatz/Foto/Zeitung/Musik/Fitness/Schwimmen/Fahrrad/Flohmarkt/Auktion/Lotterie/Casino/Dating/Haustier/Garten geben Item/Geld/XP nur einmal pro Session.

## v8-Checks (nur fehlende Teile)
- [ ] Eine SQL `sql/eisenach_rp_komplett.sql` importiert; ox_target/pma-voice/illenium-appearance/qbx_multicharacter per txAdmin-Rezept installiert, Startreihenfolge aus custom.cfg.
- [ ] Auge/Alt an Jobcenter/Rathaus/Polizei/Klinikum/Handyladen/Autohaus zeigt SQL-Labels; ohne ox_target geht [E] am Ort.
- [ ] `/lager` am eigenen Haus, `/gang lager`, `/assevaten` nur Polizei im Dienst; Stash-Inhalte bleiben nach Neustart.
- [ ] `/funk 2` nur Polizei im Dienst mit Funkgerät; falscher Job/Dienst wird abgelehnt; `/funk aus` geht.
- [ ] `/aussehen` öffnet illenium-appearance (falls installiert); Outfits weiter per `/kleidung` aus SQL.
- [ ] `/schluessel geben|entziehen` nur Besitzer; `/tuning KENNZEICHEN` nur Mechaniker im Dienst, Besitzer-Konto wird belastet.
- [ ] `/rechnung stellen` nur Einsatz-Job im Dienst; `/rechnung zahlen ID` bucht um; überfällige Rechnung wird Inkasso + Schufa-Minus.
- [ ] `/gang erstellen`, Einladung annehmen, Kasse einzahlen/auszahlen mit Rechten, Gebiet beanspruchen, `/gang gebiete` stimmt.
- [ ] NPCs an Rathaus/Bahnhof/Markt/Schloss sprechen per Auge/[E]/`/npc`; Quest annehmen, Ziel besuchen, Belohnung abholen; NPC-Shop kaufen/verkaufen.
- [ ] 112 mit „Brand …“ löst E57 in Eisenach aus + Divera-Melder Feuerwehr; 112 ohne Feuer nur Melder Rettung, keine Sirene; 110 keine Sirene/Melder.
- [ ] `/probealarm gotha` nur Feuerwehr-Leitung/Admin; `/melder bereit an`, Rückmeldung komme/nicht/spaeter und `/melder status` stimmen.

## v9-Checks (Job-Ketten, Handy-Apps, neue Orte)
- [ ] Eine SQL `sql/eisenach_rp_komplett.sql` importiert; `/kette` als Mechaniker/Taxi/Bus/Paket/Müll/Lieferant/Shop/Polizei/Rettung/Feuerwehr im Dienst zeigt Schritt + Wegpunkt.
- [ ] Am Ort `/kette fertig` startet Dauer, zu früh fertig wird abgelehnt, Belohnung nur einmal, Taxi gibt Sterne + Bonus, Schichtbonus nach 3 Ketten.
- [ ] `/handyapps` zeigt Anrufe/SMS/Bank/Kleinanzeigen/News/Jobangebote/Divera/Wetter mit aktuellen Daten.
- [ ] `/stadt` zeigt Waltershausen, Bad Salzungen, Ruhla, Wutha-Farnroda; Häuser dort kaufbar; Bus-Linien ab Eisenach gehen.

## Struktur (v10, eigene Ordner)

Jeder Bereich hat seinen eigenen Ordner und ist eingetragen: fxmanifest.lua in jedem Ordner, Start-Reihenfolge in `config/custom.cfg`, Registry in SQL `rp_resource_registry` (in sql/eisenach_rp_komplett.sql). config.lua enthaelt nur Technik, alle Spieldaten stehen in SQL.

```
resources/
  [core]/
    admin/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    core/  (client.lua, server.lua, config.lua, fxmanifest.lua, html/)
    datenbank/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    items/  (client.lua, server.lua, config.lua, fxmanifest.lua, html/)
    loadscreen/  (client.lua, server.lua, config.lua, fxmanifest.lua, html/)
    stadt/  (client.lua, server.lua, config.lua, fxmanifest.lua)
  [fraktionen]/
    feuerwehr/  (client.lua, server.lua, config.lua, fxmanifest.lua, html/)
    gericht/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    makler/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    polizei/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    presse/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    rettungsdienst/  (client.lua, server.lua, config.lua, fxmanifest.lua)
  [jobs]/
    bus/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    jobcenter/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    lieferung/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    muell/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    opel/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    paket/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    shop/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    taxi/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    werkstatt/  (client.lua, server.lua, config.lua, fxmanifest.lua)
  [spieler]/
    charakter/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    handy/  (client.lua, server.lua, config.lua, fxmanifest.lua, html/)
    hud/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    inventar/  (client.lua, server.lua, config.lua, fxmanifest.lua)
  [wirtschaft]/
    bank/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    firmen/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    markt/  (client.lua, server.lua, config.lua, fxmanifest.lua)
  [immobilien]/
    haeuser/  (client.lua, server.lua, config.lua, fxmanifest.lua)
  [crime]/
    aktivitaeten/  (client.lua, server.lua, config.lua, fxmanifest.lua)
    gangs/  (client.lua, server.lua, config.lua, fxmanifest.lua)
  [fahrzeuge]/
    fahrzeuge/  (client.lua, server.lua, config.lua, fxmanifest.lua)
```

Feuerwehr: E57-Sirene nur Feuerwehr + Divera-Melder (html/). Rettungsdienst: Divera ohne Sirene. Polizei: Leitstelle/MDT/Fahndung. Job-Ordner (taxi, bus, muell, paket, lieferung, shop) haben eigenen Dienstplan/Wegpunkt, Dienst/Gehalt/Ketten laufen zentral ueber jobcenter. Opel und Werkstatt haben ihren eigenen Code (Produktionskette bzw. Schluessel/Tuning).

## v11 – Alles als eine SQL
- [ ] Nur `sql/eisenach_rp_komplett.sql` importiert, keine alten Einzeldateien (werden gelöscht)
- [ ] 154 Tabellen vorhanden, 120 Häuser, 107 Items, 37 Aktivitäten

## v13 prüfen
- [ ] `/mining` Menü dunkel/orange, Anlage kaufen/starten/stoppen, Wartburg-Coin nur Spielgeld, Verkauf mit Tageslimit
- [ ] `/einreise` Bewerbung senden, als Admin `/einreise liste` und annehmen/ablehnen
- [ ] `/notizblock neu Test`, `/notizblock`, `/notizblock loeschen ID`

## v14 prüfen
- [ ] Polizei im Dienst: `/polizei`, `/leitstelle110`, `/streife start`
- [ ] `/kontrolle ID GRUND`, `/festnahme ID GRUND`, `/durchsuchen ID`, `/entfesseln ID`
- [ ] `/akte NAME`, `/asservat liste`, `/kamera liste`, `/panik`

## v15 Grosse Runde: alle offenen Funktionen (ohne Live-Test)

Daniel: „Baue alles Funktionen“. Alle TODO-Punkte, die ohne Live-Test
möglich sind, wurden gebaut, danach neue sinnvolle Funktionen ergänzt.
10 neue eigene Resources, alles SQL in der einen Datei
`sql/eisenach_rp_komplett.sql`, Menüs dunkelblau-schwarz mit Orange,
100% Selfmade, kein echtes Geld/Krypto:

- **Admin Plus** (`admin_plus`): `/adminplus`, `/spielersuche`,
  `/spielerakte`, `/wirtschaftsaudit`, `/wartung`, `/teamnotiz`
- **Feuerwehr/Rettung Plus** (`einsatz_plus`): `/feuerwehrplus`,
  `/rettungplus`, `/brandherd`, `/wasserstelle`, `/triage`,
  `/patientenakte`, `/krankenhaus`, `/einsatzplan` (E57 nur Feuerwehr,
  Divera Feuerwehr+Rettung bleibt)
- **Jobs Plus** (`jobs_plus`): `/karriere`, `/auftragsbrett`,
  `/craftingbaum`, `/firmenvertrag`, `/dienstplan`, `/befoerderung`
  (Aufstieg bis Leitung/Inhaber, Crafting-Tech-Tree, Firmenverträge)
- **Handy Plus** (`handy_plus`): `/gruppenchat`, `/kalender`,
  `/erinnerung`, `/lautsprecher`, `/sos`, `/kontaktteilen`
- **Wirtschaft/Bank Plus** (`wirtschaft_plus`): `/dauerauftrag`,
  `/sparkonto`, `/versicherung`, `/steuer`, `/steuerzahlen`,
  `/kreditrechner`, `/versteigerung`
- **Häuser Plus** (`haeuser_plus`): `/hausplus`, `/vermieten`, `/mieten`,
  `/mitbewohner`, `/hausausbau`, `/gebaeudeversicherung`,
  `/zwangsversteigerung` (alle Häuser weiter kaufbar)
- **Fahrzeuge Plus** (`fahrzeuge_plus`): `/autovermietung`, `/leasing`,
  `/fahrzeugversicherung`, `/kilometerstand`, `/abschleppauktion`
- **Crime Plus** (`crime_plus`): `/heistplan`, `/bauplan`,
  `/territoriumskrieg`, `/hehlerplus`, `/fluchtplan`, `/gangsteuer`
  (Heists mit Bauplänen, nur Spielgeld, NPC-Zeugen/Polizei aktiv)
- **Stadtleben Plus** (`stadtleben_plus`): `/veranstaltung`,
  `/tourismus`, `/hotel`, `/gerichtstermin`, `/anwalt`,
  `/fuehrerscheinklassen`, `/saison`
- **Freizeit Plus** (`freizeit_plus`): `/verein`, `/sportturnier`,
  `/sammlung`, `/hobby`, `/gartenplus`

Dazu 12 neue Items mit eigenen SVG-Bildern, neue Menüpunkte/Handy-Apps,
Settings, Seeds (Wasserstellen, Aufträge, Crafting-Baum, Mietwagen,
Heist-Baupläne, Events, Hotels, Anwälte, Führerscheinklassen, Saison,
Turniere, Versteigerungen) und Registry-Einträge. Offen bleibt nur, was
echten Live-Test/Blender-Export braucht (siehe TODO.md).


## v16-Checks (Systemcheck, Live-Test, Anleitungen)
- [ ] `INSTALLATION.md` Schritt für Schritt durchgegangen, `FEHLERBEHEBUNG.md` griffbereit
- [ ] `/systemcheck` als Admin: alle Checks OK (Tabellen/Items/Häuser/Jobs/Orte/Settings/Resources/Aktivitäten), Lauf in `rp_system_check_runs`
- [ ] `/dbstatus` zeigt rp-Tabellen, letzte Migration `21_v16_systemcheck_livetest`, Charaktere, Online-Spieler
- [ ] `/livetest` zeigt 18 Schritte; `/livetest fertig db_import` hakt ab, `/livetest offen db_import` öffnet wieder, Reset nur Owner
- [ ] Support kann `/livetest`/`/dbstatus` sehen, aber nicht abhaken; normaler Spieler bekommt Ablehnung
- [ ] `/backupinfo` zeigt Backup-/Update-Ablauf ohne Passwörter

## v17-Checks (Menüs überall)

- [ ] F1 öffnet Hauptmenü dunkelblau-schwarz/orange, 20 Kategorien sichtbar
- [ ] Suche findet z. B. MDT, Hauskauf, Schufa; Enter/Doppelklick führt aus
- [ ] ★ setzt Favorit, `/favoriten` zeigt ihn; `/menueverlauf` zeigt Zuletzt genutzt
- [ ] `/polizeimenu`, `/feuerwehrmenu`, `/jobmenu`, `/bankmenu`, `/hausmenu` öffnen Bereiche
- [ ] Am Polizei-/Klinikum-/Rathaus-Ort: ox_target oder [E] öffnet Bereichs-Menü

## v18-Checks (Start & Hilfe)

- [ ] `/startmenu` zeigt Willkommen, Tutorial-Stand, Hilfe, Bonus, Einstellungen
- [ ] `/tutorial` Schritte der Reihe nach, falsche Reihenfolge wird abgelehnt, Belohnung nur einmal aufs Konto
- [ ] `/hilfecenter` und `/hilfecenter job` finden Artikel
- [ ] `/einstellungen` zeigt Werte, `/einstellungen hud aus` geht, falscher Wert wird abgelehnt
- [ ] `/feedback Test` und `/bugmelden Test` gehen, Stunden-Limit greift, Team sieht `/feedbackliste`, Admin `/feedbackfertig ID`
- [ ] `/tagesbonus` einmal pro Tag, zweiter Versuch am selben Tag abgelehnt, Streak steigt am Folgetag
- [ ] `/spielzeit` zählt Minuten, `/spielzeit abholen` nur bei erreichtem Meilenstein und nur einmal
- [ ] Alle 51 fxmanifests `fx_version 'cerulean'`, Server startet ohne Manifest-Fehler

## v19-Checks (Stadt-Dynamik)

- [ ] `/stadtlage` zeigt Wetter, Verkehr, Marktpreise und Preisalarme im Menü
- [ ] `/stadtwetter` zeigt Vorhersage, Wetter ist für alle Spieler gleich
- [ ] `/verkehrslage` zeigt Stufe, Verkehrsdichte passt zur Stufe
- [ ] `/marktpreise` zeigt Trend/Nachfrage, Preise bleiben 60–160 Prozent Basis
- [ ] `/preisalarm kaffee 3` setzen, `/preisalarm liste` zeigt ihn, Löschen geht
- [ ] Admin `/wetterwechsel` und `/stadtupdate` gehen, Spieler ohne Admin nicht

## v20-Checks (Sozial + Unwetter/Katastrophen)

- [ ] `/sozial` Menü, `/freund ID` Anfrage, annehmen/ablehnen, `/freunde`
- [ ] `/blockieren ID`, `/blockliste`, `/entblocken CITIZENID`
- [ ] `/ruf ID GRUND` in der Nähe, `/meinruf`, `/status`, `/stimmung`
- [ ] `/geschenk ID BETRAG` nur Spielgeld, Limit und Nähe geprüft
- [ ] Admin `/katastrophe orkan alle`: Sirene/Handy-Warnung, Wetter,
      Einsätze Feuerwehr/Rettung/Polizei, `/sperren`, `/warnstufe`
- [ ] `/evakuieren` in Gefahrenzone zum Sammelpunkt, `/schadenmelden`
- [ ] Admin `/katastropheende`: Entwarnung, Wetter normal, Einsätze erledigt

## v21-Checks (Bürgeramt Plus)

- [ ] `/buergeramt` Menü am Rathaus Eisenach/Gotha, Antrag nur in der Nähe
- [ ] `/dokumentantrag personalausweis`: Gebühr Spielgeld, Status beantragt, nach Bearbeitungszeit bereit
- [ ] `/dokumentabholen`: Item im Inventar, Status gültig mit Gültigkeit, `/dokumente` zeigt Nummer
- [ ] `/dokumentzeigen ID` in der Nähe, `/dokumentpruefen ID` nur Polizei/Gericht/Admin
- [ ] `/dokumentverlust personalausweis`: gesperrt, Polizei-Leitstelle informiert, Neuantrag möglich
- [ ] `/buergertermin reisepass`, `/buergertermin`, `/buergertermin absagen`
- [ ] `/notfallkontakt Max Muster 0151000000` speichern und wieder ansehen

## v25-Checks (Energie Plus / Stadtwerke-Job)
- [ ] Jobcenter: Stadtwerke Eisenach direkt annehmbar, `/dienst` an Stadtwerken Eisenach/Gotha
- [ ] `/energie` Menü, `/stromvertrag` Tarifliste, `/stromvertrag strom` nur an Stadtwerken, Items im Inventar F2
- [ ] `/meinevertraege`, `/zaehlerstand strom`, `/abschlag` nur Spielgeld, `/vertragkuendigen ID`
- [ ] `/solar` installieren, `/solarertrag` Pause und Grenzen aus SQL
- [ ] Kunde `/stoerungmelden Stromausfall`, Stadtwerke ohne Dienst `/energiequeue` abgelehnt
- [ ] Stadtwerke im Dienst `/energiequeue`, `/stoerungannehmen ID`, `/stoerungbeheben ID` nur vor Ort
- [ ] Bezahlung Anteil Spieler + Rest Stadtwerke-Konto, `/energiebilanz`, Kunde bekommt Nachricht

## v24-Checks (Audit + Inventar mit Gewicht)
- [ ] F2 `/inventar` eigenes Menü, Gewicht aktuell/max, `/inventarox` ox_inventory
- [ ] Dokumente/Zertifikate/Staplerschein/Rezept/Impfpass als Items mit Bild im Inventar
- [ ] `/itemnutzen`, `/itemzeigen ID ITEM`, `/itemgeben ID ITEM`, `/itemwegwerfen ITEM`, Dokumente geschützt
- [ ] `/hotbar 1 ITEM`, `/hotbar`, `/meinlager`, `/lager` Haus, `/fahrzeuglager KENNZEICHEN`
- [ ] Gewicht: Warnung fast voll/voll, schweres Item blockiert, Rucksack +15 kg, Tasche +8 kg
- [ ] Feuerwehr im Dienst `/feuerwehrplus`, `/brandherd melden Feuer` Alarm Leitstelle/Divera/E57

## v24-Checks (Gesundheit per Rettungsdienst-Spieler)
- [ ] Patient `/untersuchung` stellt nur Anfrage, keine Auto-Behandlung, Warteschlange + Divera an Rettungsdienst
- [ ] Rettungsdienst ohne Dienst `/rettungsqueue` abgelehnt, mit `/dienst` Queue sichtbar
- [ ] `/patientannehmen ID`, Patient bekommt Nachricht, `/behandeln ID` nur in Nähe des Patienten
- [ ] Bezahlung erst bei Behandlung: Patient zahlt Spielgeld, Anteil Spieler + Rest Fraktion, `/rettungsbilanz`
- [ ] `/impfung ID grippe`, `/blutspende ID`, `/rezept ID`, `/krankmeldung ID 2` nur durch Rettungsdienst-Spieler
- [ ] Kein Rettungsdienst im Dienst: Anfrage bleibt Warteschlange, nur Notfall-Hinweis 112

## v24-Checks (Umwelt Plus)
- [ ] `/umwelt` Menü, `/sammeln` nur an Sammelstelle Eisenach/Gotha, Pause aus SQL
- [ ] `/pfand` nur am Pfandautomat, Spielgeld je Flasche, `/recycling` nur am Recyclinghof
- [ ] `/sperrmuell buchen` Gebühr nur Spielgeld, `/sperrmuell`, `/sperrmuell absagen ID`
- [ ] `/stadtputz` Belohnung nur Spielgeld, `/umweltbilanz` Punkte und Stufe
- [ ] `/muellmelden Test` Meldung an Polizei/Ordnungsamt, Pause aus SQL

## v23-Checks (Gesundheit Plus)
- [ ] `/gesundheit` Menü, `/arzttermin` Liste mit 6 Leistungen
- [ ] `/arzttermin vorsorge` Gebühr nur Spielgeld, max. 3 offene Termine, `/meinetermine`, `/terminabsagen ID`
- [ ] `/untersuchung` und `/impfung grippe` nur am Klinikum Eisenach/Gotha, Pause aus SQL
- [ ] `/impfpass`, `/blutspende` mit Pause und Spielgeld, `/gesundheitsakte` und zeigen in der Nähe
- [ ] `/rezept` erst nach Untersuchung, `/medikament` nur an Apotheke mit gültigem Rezept
- [ ] `/krankmeldung 2` nur am Klinikum

## v22-Checks (Bildung Plus)
- [ ] `/bildung` Menü, `/kurse` Liste mit 8 Kursen
- [ ] `/kurseinschreiben erste_hilfe` Gebühr nur Spielgeld, max. 3 aktive Kurse
- [ ] `/lektion` nur an Volkshochschule Eisenach/Gotha, Lernpause aus SQL
- [ ] `/kurspruefung` erst nach allen Lektionen, Zertifikat + Note bei Bestehen
- [ ] `/zertifikate` und `/zertifikatzeigen ID` in der Nähe

## v26-Checks (Bauhof Plus)

- [ ] Bauhof-Job im `/jobcenter` annehmen, `/dienst` am Bauhof Eisenach/Gotha, Gehalt/Ränge stimmen
- [ ] `/bauhof` Menü dunkel/orange, `/strassenschaden` zeigt Arten mit Belohnung aus SQL
- [ ] `/strassenschaden schlagloch TEXT` legt Meldung + Leitstellen-Einsatz an, Meldezettel im Inventar F2 mit Bild/Gewicht
- [ ] Ohne Bauhof im Dienst bleibt Meldung in Warteschlange, kein NPC repariert
- [ ] Bauhof im Dienst: `/bauhofqueue`, `/bauhofannehmen ID`, `/bauhofreparieren ID` nur vor Ort, Anteil/Konto/Melder-Info stimmen
- [ ] `/bauhofmaterial` nur am Bauhof und mit Gewichtsbeschränkung, `/winterdienst` nur im Dienst mit Pause
- [ ] Items Bauhof-Ausweis/Meldezettel/Material, Streusalz, Verkehrshütchen in SQL, ox-Snippet und Bildern vorhanden

## v27-Checks (Pflege Plus)

- [ ] Pflege nur per `/fraktion` bewerben/annehmen, nicht im `/jobcenter`, `/dienst` am Seniorenheim Eisenach/Gotha, Gehalt/Ränge stimmen
- [ ] `/pflege` Menü dunkel/orange, `/pflegeanfrage` zeigt Arten mit Gebühr aus SQL
- [ ] `/pflegeanfrage betreuung TEXT` legt Anfrage + Leitstellen-Einsatz an, Anfragezettel im Inventar F2 mit Bild/Gewicht
- [ ] Ohne Pflege im Dienst bleibt Anfrage in Warteschlange, kein NPC betreut, Notfall-Hinweis 112
- [ ] Pflege im Dienst: `/pflegequeue`, `/pflegeannehmen ID`, `/pflegeerledigen ID` nur vor Ort, Gebühr/Anteil/Konto/Bürger-Info/Nachweis stimmen
- [ ] `/pflegematerial` nur am Seniorenheim und mit Gewichtsbeschränkung
- [ ] Items Pflege-Ausweis/Anfragezettel/Pflegeset/Pflege-Nachweis/Seniorenkarte in SQL, ox-Snippet und Bildern vorhanden

## v28-Checks (Ordnungsamt Plus)

- [ ] Ordnungsamt nur per `/fraktion` bewerben/annehmen, nicht im `/jobcenter`, `/dienst` am Ordnungsamt Eisenach/Gotha, Gehalt/Ränge stimmen
- [ ] Bürger: `/ordnungmeldung falschparken TEXT`, Meldezettel-Item, `/meineordnung`, Leitstellen-Einsatz und Queue stimmen
- [ ] Ohne Ordnungsamt im Dienst bleibt Meldung in Warteschlange, kein NPC prüft, Notfall-Hinweis 112
- [ ] Ordnungsamt im Dienst: `/ordnungqueue`, `/ordnungannehmen ID`, `/ordnungerledigen ID` nur vor Ort, Prämie/Anteil/Konto/Melder-Info/Nachweis stimmen
- [ ] `/ordnungmaterial` nur am Ordnungsamt, Gewichtsbeschränkung greift
- [ ] Items Ordnungsamt-Ausweis/Meldezettel/Knöllchenblock/Nachweis/Lärmmessgerät in SQL, ox-Snippet und Bildern vorhanden
