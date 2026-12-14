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
    alle `eisenach_*`-Resources, das SQL-Schema mit allen Seeds, alle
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
    `/hud` oder F9.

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

## Arbeitsweise

- Entwicklung läuft 24/7 in Runden alle 6 Stunden, Feedback nur zwischen
  06:30 und 21:30 Uhr. Jede Runde: bauen, prüfen (Lua/SQL/Events/ACE/
  Secret-Scan), interne ZIP, GitHub-Upload, Info an Daniel.
- Keine Rückfragen: Entscheidungen werden realistisch selbst getroffen.
- Ehrliche Grenzen werden im Feedback genannt, nichts wird als fertig
  verkauft, was nicht geprüft ist.
