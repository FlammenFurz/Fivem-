# Eisenach RP – Manifest

Eisenach RP ist Daniels eigener FiveM-RP-Server mit QBox. Er wird
eigenständig und ohne Rückfragen realistisch weiterentwickelt, Stufe für
Stufe, von Grund auf. Daniel bekommt immer Infos zu jeder Runde. Dieses
Manifest hält die Leitprinzipien und die Ideen fest, nach denen gebaut wird.

## Leitprinzipien

1. **Alles per Datenbank.** Alle Spieldaten stehen in SQL-Tabellen
   (MariaDB + oxmysql): Spieler, Konten, Jobs, Items, Häuser, Fahrzeuge,
   Firmen, Einstellungen, Orte, Texte. Keine JSON-Spieldaten, keine fest
   verdrahteten Preise im Code. Werte ändern heißt: SQL ändern, dann
   `/dbreload` – kein Code muss angefasst werden.
2. **Items mit Bildern.** Jedes Item steht zentral in `rp_items` mit Name,
   Beschreibung, Kategorie, Gewicht, Preisen und Bildpfad – und zu jedem
   Item gibt es ein eigenes Bild (SVG im grün-goldenen Eisenach-RP-Stil).
   Im Spiel zeigt `/items` alle Items mit Bildern.
3. **Alle Häuser kaufbar.** Nicht nur ein Katalog: 64 Häuser in 8
   Stadtteilen plus Kaufanfrage an jedem beliebigen Wohnhaus (`/hauskauf`),
   mit Anzahlung, Raten, Schlüsseln, Mitbewohnern, Lager, Kleiderschrank,
   Möbeln, Weiterverkauf und Zwangsversteigerung.
4. **Handy-Notrufe an Polizei und Leitstelle.** Anrufe über 110/112 kommen
   bei der Polizei bzw. Rettung/Feuerwehr an. Spieler, die sich im Handy
   als Leitstelle eingetragen haben, erhalten die Anrufe und Einsätze.
5. **Staatliche Fraktionen nur per `/fraktion`.** Polizei, Rettungsdienst,
   Feuerwehr, Gericht, Makler und Presse – also alle, die Menschen helfen
   oder etwas bestimmen können – gibt es nicht im Jobcenter. Beitritt nur
   per Bewerbung an die Leitung, Einladung durch den Boss oder Admin.
   Bewerbungen, Einladungen und Verlauf stehen in SQL.
6. **Jobcenter-Jobs direkt.** Opel-Werk, Werkstatt, Müllabfuhr, Taxi, Bus,
   Paketdienst, Lieferfahrer und Tankstelle/Shop nimmt man direkt im
   Jobcenter an (`/jobcenter`), ohne Bewerbung.
7. **Realistische Wirtschaft.** Echte Euro-Preise und -Gehälter, Konten mit
   Transaktions-Log, Firmen mit Lieferketten und Lager, Pacht, Marktplatz,
   Tagesaufgaben. Kein Geld aus dem Nichts: alles serverseitig geprüft und
   atomar gebucht, Schutz vor Doppelkäufen und Doppelbelohnungen.
8. **Deutsche Texte.** Alle Menüs, Hilfen, Regeln und Anleitungen auf
   Deutsch, Orte und Jobs mit Eisenach-Bezug: Wartburg, Opel-Werk,
   St. Georg Klinikum, Bahnhof, Altstadt.
9. **GitHub immer aktuell.** Jede geprüfte Entwicklungsrunde wird
   automatisch und ohne vorherige Erlaubnis in Daniels Repository
   `FlammenFurz/Fivem-` hochgeladen. Daniel bekommt danach die Info mit Link.
10. **ZIP nur auf Daniels „fertig“.** Die fertige ZIP-Datei wird erst
    geschickt, wenn Daniel ausdrücklich „fertig“ sagt. Bis dahin gibt es nur
    Feedbacks zum Stand und den aktuellen Code auf GitHub.
11. **100% Selfmade.** Das Eisenach-RP-Script ist komplett selbst erstellt:
    alle eigenen Resources in den Kategorie-Ordnern, das SQL-Schema mit allen Seeds, alle
    deutschen Texte, alle Item-Bilder und das Logo sind eigenständig von
    uns gemacht. Keine kopierten Scripts, keine geleakten oder gekauften
    Scripts, keine fremden Code-Snippets. Andere Server dienen nur als
    Ideen-Vorbilder, jede Funktion wird eigenständig nachgebaut.
    QBox (`qbx_core`), `ox_lib`, `oxmysql` und `ox_inventory` sind nur
    Standard-Framework-Abhängigkeiten, die Daniel selbst per txAdmin-Rezept
    installiert – sie gehören nicht zu unserem Script und werden nicht
    mitgeliefert oder verändert. Die Dateien in `snippets/` sind nur
    unsere eigenen Datenlisten (Jobs/Items aus SQL) in dem Format, das
    diese Frameworks erwarten.

12. **Design: klein, modern, oben rechts.** Das HUD ist viel kleiner als
    üblich, sitzt oben rechts und ist modern und schlicht: Bargeld, Konto
    und Job kompakt, Hunger/Durst/Stress als schmale Balken mit Prozent.
    Menüs sind modern und schlicht in Grün/Gold gehalten – nichts
    Überladenes, der Blick bleibt auf dem Spiel. Ein-/ausblenden mit
    `/hud` oder F9. **Handy und Charakter nur auf Aufruf:** Handy öffnet/
    schließt mit **Taste I** (ESC schließt), Charakter-Menü mit **F5**
    oder `/charakter`, Inventar mit **F2** oder `/inventar`, Items mit F6.
    Dauerhaft sichtbar ist nur das kleine HUD. Alle Tasten stehen in
    `rp_settings` (`key_handy`, `key_charakter`, `key_inventar`, `key_hud`,
    `key_items`) und können von Daniel geändert werden.
13. **Eigenes Handy + SIM wie im echten Leben.** Im Handyladen Eisenach
    kauft man echte Handy-Modelle als Namen – Nokia G42 (Start-Handy),
    Samsung Galaxy A55/S24, Motorola Edge 50, Xiaomi 14, Google Pixel 9,
    Huawei Pura 70, OnePlus 12, iPhone 15/16 – mit Preis, Farbe, Speicher,
    Kamera, Akku, eigenem Klingelton und eigenem generischem SVG-Bild
    (keine kopierten Marken-Logos). Dazu SIM-Karten **aller Anbieter**:
    Telekom, Vodafone, O2, 1&1, Aldi Talk, Lidl Connect, Congstar, Blau,
    Simyo und Freenet, jeweils Prepaid und/oder Vertrag mit Daten,
    Minuten/SMS, Laufzeit, Vorwahl und Empfang in Eisenach. Ohne SIM keine
    Anrufe/SMS, Notruf 110/112 geht immer; Prepaid ohne Guthaben nur
    eingehend; Vertrag wird monatlich abgebucht, sonst Mahnung/Sperrung.
    Rufnummernmitnahme beim Anbieterwechsel ist möglich. Anzeige von
    Modell, Anbieter, Tarif, Guthaben/Daten und Akku im Handy (Taste I)
    und im Charakter-Menü (F5).

## Ideen und Roadmap

### Städte und Welt
- [x] **Eisenach als Hauptstadt**: Rathaus, Polizei, Klinikum, Opel-Werk,
      Bahnhof, Wartburg, 8 Stadtteile, 64 kaufbare Häuser
- [x] **Gotha als zweite Stadt**: Schloss Friedenstein, Hauptmarkt, Bahnhof,
      Polizei- und Klinik-Außenstellen, eigene Häuser, Verbindung
      Eisenach ↔ Gotha (Bus/Taxi/Straßenbahn), Notrufe mit Stadt-Zuständigkeit
- [ ] **Waltershausen** als dritte Stadt mit eigenen Jobs und Häusern
- [ ] **Bad Salzungen** als vierte Stadt (Kurstadt, Therme, Kliniken)
- [ ] **Dörfer dazwischen**: Ruhla, Wutha-Farnroda, Krauthausen, Mihla,
      Treffurt – kleine Orte mit Shop, Häusern und Buslinie
- [ ] Stadtgrenzen und Zuständigkeiten überall: Polizei/Rettung je Stadt,
      Leitstelle sieht die Stadt des Anrufs

### Jobs und Fraktionen
- [x] 14 Jobs mit Rängen, Dienst, Gehalt alle 15 Minuten, Aufgaben
- [x] Fraktionen nur per `/fraktion` (Bewerbung/Einladung), Jobcenter direkt
- [x] **Opel-Produktionskette**: 7 Stationen, Qualität/Ausschuss,
      Schichtziel und Schichtbonus
- [ ] **Job-Ketten für alle Jobs**: Mechaniker (Diagnose → Teile → Reparatur
      → Probefahrt), Taxi (Fahrgäste mit Zielen und Trinkgeld), Bus (Linien
      mit Haltestellen und Fahrplan), Paketdienst (Touren mit Adressen),
      Müllabfuhr (Routen), Lieferfahrer (Firmen beliefern), Shop (Kasse,
      Regale, Bestellungen)
- [ ] Fraktions-Akten vertiefen: Dienstpläne, Beförderungen mit Verlauf,
      Abmahnungen, Fraktionskasse und Fuhrpark je Fraktion
- [ ] Zweitjob und Skillbaum weiter ausbauen (Job-Level, Lohnbonus)

### Spieler und Stadtleben
- [x] HUD klein/modern/oben rechts, Menüs schlicht in Grün/Gold
- [x] Handy nur auf Aufruf (Taste I, ESC schließt), Charakter F5, Inventar F2
- [x] Handy-Modelle (Nokia/Samsung/iPhone/Pixel/Xiaomi/Huawei/OnePlus/
      Motorola) mit Klingeltönen + SIM aller Anbieter (Prepaid/Vertrag)
- [ ] **Handy-UI vertiefen**: Anruf-Anzeige, Apps für Bank, Kleinanzeigen,
      Stadtnews, Jobangebote, Wetter, Leitstellen-App für Fraktionen
- [x] Häuser mit Innenraum, Lager, Kleiderschrank, Möbeln
- [ ] Haus-Innenräume je Stil, Garten/Garage ausbauen, Nachbarschaften
- [x] **Firmen und Lieferketten**: gründen, Mitarbeiter, Großhandel,
      Bestellungen mit Lieferzeit, Firmenlager, Buchungen
- [ ] Firmen-Supply-Chains vertiefen: Produktion, Verträge zwischen Firmen,
      Pacht für Tankstelle/Werkstatt/Kiosk/Supermarkt mit Umsatzbeteiligung
- [x] **Gericht und Beweise**: Beweise sichern, Anklage, Verhandlung,
      Urteil, Haft und Kaution, MDT mit Akten und Fahndungen
- [ ] Gerichts-Termine mit Kalender, Anwälte als Job, Vorstrafenregister
- [x] **Saison-Events**: Weihnachtsmarkt Eisenach mit Ständen
- [ ] Weitere Events: Stadtfest, Wochenmarkt, Wartburg-Fest, Silvester,
      Ostermarkt – alles per SQL ein-/ausschaltbar
- [x] **Wartburg-Führungen** und Gastronomie mit Speisekarte
- [ ] Tourismus ausbauen: Souvenirs, Stadtführungen, Hotel
- [x] **Fahrschule und TÜV**: Theorie-Quiz, Praxisprüfung, HU-Plakette
- [ ] Führerscheinklassen (Motorrad, LKW, Bus) mit eigenen Prüfungen
- [x] Tagesaufgaben und Erfolgspunkte, Haustiere, Crafting, Angeln

### Technik und Team
- [x] **Admin-Rollen**: Owner > Admin > Mod > Support mit abgestuften
      Rechten und Geldlimits, Reports mit Priorität, Sicherheitsprotokoll
- [ ] Admin-Menü als Oberfläche statt nur Befehle, Spieler-Suche mit Akte
- [x] Alles per Datenbank mit `/dbreload`, Items mit Bildern, SVG-Logo
- [x] 100% Selfmade: kein fremder Code, nur Framework-Abhängigkeiten
- [ ] Performance: Caches, Indizes, Rate-Limits weiter härten
- [ ] **Live-Test und Installation**: MariaDB + txAdmin/QBox-Rezept auf
      Daniels Windows-PC, eigener Cfx.re-Schlüssel (nur von Daniel
      eingetragen), SQL-Import 01–07, Test-Checkliste im Spiel durchgehen
- [ ] Nach dem Live-Test: Fehler aus dem echten Spiel beheben, Balance
      (Gehälter/Preise) nach Daniels Rückmeldung feinjustieren

- [x] **Bürgeramt Plus (v21)**: Dokumente beantragen/abholen, Termine,
      Verlustmeldung, Dokument zeigen/prüfen, Notfallkontakt – alles SQL
- [x] **Bauhof Plus (v26)**: Bauhof-Job im Jobcenter, Straßenschäden
      melden, Reparaturen/Winterdienst nur per Bauhof-Spieler im Dienst,
      Material und Items mit Bildern – alles SQL

- [x] **Pflege Plus (v27)**: Pflege-Fraktion nur per /fraktion,
      Seniorenheim Eisenach/Gotha, Anfragen und Betreuung nur per
      Pflege-Spieler im Dienst, Material und Items mit Bildern – alles SQL

## Arbeitsweise

- Entwicklung läuft 24/7 in Runden alle 6 Stunden, Feedback nur zwischen
  06:30 und 21:30 Uhr. Jede Runde: bauen, prüfen (Lua/SQL/Events/ACE/
  Secret-Scan), interne ZIP, GitHub-Upload, Info an Daniel.
- Keine Rückfragen: Entscheidungen werden realistisch selbst getroffen.
- Ehrliche Grenzen werden im Feedback genannt, nichts wird als fertig
  verkauft, was nicht geprüft ist.

## Bezahlen, Schulden & Schufa (Ingame, kein echtes Geld)

- **Bezahlmethoden** in SQL (`rp_payment_methods`): Bargeld, EC-Karte/Girocard,
  Kreditkarte Visa/Mastercard, PayPal, Klarna Rechnung/Ratenkauf,
  SEPA-Überweisung, Handy-Bezahlen (NFC), Gutschein – mit Gebühren/Limits.
- **Ingame-Konten**: Sparkassen-Girokonto, PayPal-Konto (aufladen vom
  Girokonto), Klarna-Konto mit Kreditrahmen nach Bonität, Kreditkarten mit
  Monatsabrechnung. Kein echtes Konto, kein echtes Geld.
- **EC-Karte** bei der Sparkasse beantragen (`/eckarte beantragen PIN`):
  eigene PIN (gehasht in SQL), Kontaktlos-Limit 50 €, Tageslimit 1.000 €,
  sperren/entsperren, Ersatzkarte gegen Gebühr, Karte als Item mit Bild.
  3× falsche PIN = Karte gesperrt.
- **Schufa/Bonität**: Score 0–1000 pro Charakter (`rp_credit_scores`),
  Verlauf mit Einträgen (`rp_schufa_entries`): Kredit, Raten pünktlich/
  verspätet, Mahnung, Inkasso, Pfändung, Handyvertrag, Hausfinanzierung.
- **Schulden** (`rp_debts`): Sparkassen-Kredit, Klarna-Rechnung/Raten,
  Handyvertrag, Hausfinanzierung, Bußgelder. Monatliche Abbuchung,
  Mahnstufen 1–3 mit Gebühren, Inkasso, Pfändung bis zur Pfändungsgrenze
  (1.500 € bleiben). Warnung mit Gesamtkosten vor Kreditaufnahme.
- **Auswirkungen**: Schlechter Score = kein Klarna (unter 600), kein Kredit
  (unter 650), kein Handyvertrag (unter 550, nur Prepaid), keine
  Hausfinanzierung (unter 700) bzw. höhere Zinsen. Guter Score = höherer
  Rahmen, niedrigere Zinsen. Pünktliche Raten verbessern den Score langsam.
- **Tipps für Spieler**: Erst EC-Karte holen, PayPal nur mit Guthaben nutzen,
  Klarna/Kredit nur aufnehmen, wenn die Rate sicher vom Gehalt tragbar ist,
  Schuldenstand regelmäßig mit `/schulden` und Score mit `/schufa` prüfen.


## v7: Aktivitäten, Crime und NPC-Zeugen

- **Viele Funktionen, neutral wie böse:** Bankraub, Juwelenraub,
  Überfälle, Geldtransporter, Autodiebstahl, Einbruch, Drogen, Schwarzmarkt,
  Rennen, Schmuggel, Bestechung, Gefängnisausbruch – und Angeln, Jagen,
  Bergbau, Holzfällen, Farming, Schatzsuche, Fotografie, Zeitung, Musik,
  Fitness, Schwimmen, Fahrrad, Flohmarkt, Auktionen, Lotterie, Casino
  light, Dating-App, Haustiere, Gartenbau. Alles per Datenbank
  (`rp_activities`, Orte, Items mit Bildern, Cooldowns, Mindest-Polizei,
  Beute, Strafen in SQL), 100% Selfmade.
- **NPC-Zeugen rufen die Polizei an:** Bei Straftaten in ihrer Nähe melden
  NPC-Zeugen verzögert an die Leitstelle 110 (Ort, Tat, Beschreibung,
  Täteranzahl, Waffen, Fahrzeug/Kennzeichen wenn sichtbar); bei
  Verletzten/Unfällen auch Rettung 112. Maskierung und Nacht verringern
  Zeugen/Beschreibung, Gotha meldet an die Polizeiinspektion Gotha,
  Fehlalarme sind selten, Quelle „NPC-Zeuge“ im Dispatch/MDT, Logs in SQL.
- **Balance:** Große Raube nur mit Mindest-Polizei online, Cooldowns,
  serverseitige Prüfung, keine Duplikation, Fahndung/Spuren/Haft/Kaution/
  Gericht/Schulden/Schufa als Folgen.

## v8: Nur fehlende Teile (Daniels Vorgabe)

- **Nur Fehlendes, nichts ersetzen:** Vorhandene Jobs, Häuser, Banking,
  Handy, HUD und MDT bleiben. Neu sind nur ox_target-Interaktionen mit
  [E]-Fallback, ox_inventory-Stashes (Haus/Firma/Gang/Asservaten),
  pma-voice-Funkkanäle, illenium-appearance/qbx_multicharacter als reine
  Integration, Fahrzeug-Schlüssel teilen + Tuning, Rechnungs-System mit
  Schulden/Schufa-Folgen, Gangs mit Rängen/Kasse/Lager/Territorien und
  KI-NPCs (lokale Händler/Questgeber, Dialoge/Quests aus SQL, optionale
  KI-API nur serverseitig ohne Key im Client).
- **Alles per Datenbank:** Zielpunkte, Stashes, Funkkanäle, Tuning-Preise,
  Rechnungen, Gangs, Territorien, NPCs, Dialoge, Quests und NPC-Shops
  stehen in SQL (`sql/eisenach_rp_komplett.sql`), Werte per `/dbreload`.
- **100% Selfmade bleibt:** Keine gekauften/geleakten/kopierten Scripts,
  kein lb-phone, ps-mdt, Renewed-Banking oder qbx_hud. Frameworks sind
  nur Abhängigkeiten, die Daniel per txAdmin-Rezept installiert.
- **E57 nur Feuerwehr, Divera für Feuerwehr + Rettung:** Feuerwehr-Alarm
  löst die E57-Sirene in der ganzen Stadt aus (Standorte/Dauer in SQL,
  eigener WebAudio-Ton, Probealarm nur Leitung/Admin). Feuerwehr und
  Rettungsdienst bekommen Divera-24/7-Melder mit Rückmeldung
  (komme/komme nicht/später) und Verlauf in SQL. Rettung bekommt keine
  Sirene, Polizei nur Dispatch/Funk.
- **v9 Weiterbau:** Job-Ketten für alle Jobs wie Opel (Schritte, Dauer,
  Belohnung, Schichtbonus, Taxi-Sterne in SQL), Handy-Apps mit aktuellen
  Daten (Anrufe/SMS/Bank/Kleinanzeigen/News/Jobs/Divera) und neue Orte
  Waltershausen, Bad Salzungen, Ruhla, Wutha-Farnroda mit Häusern,
  Bus-Linien und Zuständigkeiten – alles per Datenbank, 100% Selfmade.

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
- Leitprinzip: **Eine SQL-Datei** `sql/eisenach_rp_komplett.sql` für die
  komplette Datenbank (154 Tabellen, alle Seeds). Alte Einzeldateien sind
  gelöscht (GitHub-Cleanup). Installation: MariaDB,
  eine SQL importieren, txAdmin QBox, custom.cfg.


## GitHub-Cleanup und To-Do

- GitHub wird bei jeder Runde aufgeräumt: Alles, was nicht mehr benötigt wird, wird gelöscht (alte Ordner, alte SQLs, veraltete Dateien).
- `TODO.md` enthält nur offene Punkte mit Status/Priorität; erledigte Punkte werden gelöscht, nicht abgehakt stehen gelassen.


## Menü-Design

- Viele moderne Menüs: Hauptmenü, Job, Fraktion, Handy, Bank, Haus, Fahrzeug, Admin, Emotes.
- Design eigenständig nach Stil-Vorgabe: sehr dunkles Blau-Schwarz, Karten, Orange als Akzent/Verlauf, Pillen-Tabs, Icons in orangen Kreisen, fette Versalien-Überschriften, ein dominanter Orange-Button, Ghost-Abbrechen. Nichts kopiert.
- HUD bleibt klein oben rechts und wird farblich angepasst.


## Mega-Server-Vorbilder (nur Ideen, nichts kopiert)

- Deutsch: Narco City, Grand RP DE1, HomeState, NRW RP, GVMP, LuckyV, ModernV, Peak RP, Hamburg RP.
- International: NoPixel, Prodigy, PurpleRP, GTA World, Grand RP.
- Eigenständig übernehmen: Einreise/Whitelist-Menü, Großstadt-Prinzip mit NPC-Zeugen und Kameras, Job-Aufstieg bis Inhaber, Crafting-Tech-Tree, Heists mit Bauplänen, Events und Gericht, moderne UI und MLOs, Handy-Lautsprecher und Notizblock.


## KI-Assistent im Server

- Eisenach-KI-Admin/NPC-Assistent im Spiel: Menü `/ki`, Support, Stadtinfo, Leitstelle-Hilfe.
- Server-Status-API/Webhook für Live-Infos und Discord-Bot-Anbindung vorbereiten.
- API-Key nur serverseitig als Platzhalter, keine Secrets im Client oder Repo.
- Ehrlich: Direkter Live-Zugriff erst, wenn der Server läuft und Daniel Zugang/API bereitstellt.

## v13: Mining nur als Spielgeld

- Fiktiver Mining-Job mit Wartburg-Coin: nur Spielgeld, kein echtes
  Bitcoin/Krypto, kein Mining auf Spieler-PCs, keine Auszahlung. Anlagen,
  Strom, Verschleiß, Wartung, Übertaktung, Kurs und Tageslimit in SQL.
- Einreise/Whitelist-Menü mit Bewerbung und Team-Entscheidung in SQL.
- Handy-Notizblock mit eigenen Notizen in SQL.

## v14: Polizei als Schwerpunkt

Polizei wird vertieft statt ersetzt: Leitstelle 110 mit Prioritäten, MDT-Akten,
Kontrolle, Festnahme, Beweiskette, Kameras, Verfolgung, Streife und Panikknopf
laufen in eigener Resource `polizei_plus`, komplett SQL und serverseitig geprüft.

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

## v19 Stadt-Dynamik

Ohne UE5, nur FiveM: Wetterwechsel/Vorhersage, Verkehrslage, dynamische
Marktpreise und Preisalarm als eigene Resource `stadt_dynamik`, alles SQL,
Menüs dunkelblau-schwarz/orange. Daniel-Regel: Wenn etwas fertig ist,
selbst Arbeit suchen und weiterbauen, danach nur Funktionen melden.

## v20 Sozial + Unwetter/Katastrophen

Freunde/Blockieren/Ruf/Status/Geschenke (nur Spielgeld) und starke
Unwetter/Katastrophen mit Warnstufen, Sirenen/Handy-Warnung, Einsätzen,
Sperren, Schäden und Evakuierung als eigene Resources, alles SQL,
Menüs dunkelblau-schwarz/orange, 100% Selfmade, ohne UE5 nur FiveM.

## v24 Audit + Inventar
Alles als Item im Inventar: eigenes Menü F2, ox_inventory,
Dokumente/Zertifikate/Staplerschein/Rezepte/Impfpass mit Bild,
Gewicht/Stack, benutzen/zeigen/geben/wegwerfen, Hotbar, Lager
getrennt, SQL-Speicherung. Gewichtsbeschränkung aus SQL mit
Anzeige, Warnung, Aufnahme-Blockade und Rucksack/Tasche-Bonus.

## v24 Korrektur Gesundheit
Gesundheit läuft per Spieler-Job Rettungsdienst, nicht automatisch
und nicht per NPC: Patienten-Anfrage/Warteschlange, Rettungsdienst
im Dienst nimmt an und behandelt vor Ort, Leitstelle/Divera,
Bezahlung nur Spielgeld an Spieler + Fraktion. Ohne Rettungsdienst
keine Behandlung, nur Notfall-Hinweis 112.

## v24 Umwelt Plus
Selbst gesuchte Lücke geschlossen: Pfand, Sammeln, Recyclinghof,
Sperrmüll-Termin, Stadtputz, Umweltbilanz und Müllmeldung in
Eisenach/Gotha, alles SQL, Menüs dunkelblau-schwarz/orange,
Auszahlung und Gebühren nur Spielgeld.

## v23 Gesundheit Plus
Selbst gesuchte Lücke geschlossen: Arzttermin, Untersuchung, Impfung,
Blutspende, Rezept, Apotheke und Krankmeldung am Klinikum und in der
Apotheke Eisenach/Gotha, alles SQL, Menüs dunkelblau-schwarz/orange,
Gebühren und Entschädigung nur Spielgeld.

## v22 Bildung Plus
Selbst gesuchte Lücke geschlossen: Kurse, Lektionen, Prüfung und
Zertifikate an der Volkshochschule Eisenach/Gotha, alles SQL,
Menüs dunkelblau-schwarz/orange, Gebühren und Förderung nur Spielgeld.

## v25 Energie Plus
Selbst gesuchte Lücke geschlossen: Stadtwerke-Job im Jobcenter,
Strom/Wasser/Gas-Verträge, Zählerstand, Abschlag, Solar und
Störungen, die Stadtwerke-Spieler im Dienst vor Ort beheben
(kein NPC), alles SQL, Menüs dunkelblau-schwarz/orange,
Gebühren und Belohnungen nur Spielgeld.
