# Eisenach RP – SQL-Neuaufbau v28

Von Grund auf neu gebaut, Stufe für Stufe. **Alle Spieldaten liegen in SQL-Tabellen**
(MariaDB + oxmysql) – keine JSON-Dateien mehr. Config-Dateien enthalten nur
Einstellungen, Preise und Orte. Das alte Paket (`fivem-qbox-server`) bleibt als
Backup/Referenz bestehen und wird nicht gebraucht.

**Leitprinzipien und Ideen:** siehe [MANIFEST.md](MANIFEST.md), offene Punkte: [TODO.md](TODO.md) (nur Offenes, Erledigtes wird gelöscht) – alles per
Datenbank, Items mit Bildern, alle Häuser kaufbar, Handy-Notrufe an die
Leitstelle, Fraktionen nur per `/fraktion`, Jobcenter-Jobs direkt,
realistische Wirtschaft, GitHub immer aktuell, ZIP nur auf Daniels „fertig“.

## v28 Ordnungsamt Plus: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“
(ohne UE5, nur FiveM). Selbst gefundene Lücke: Polizei und Bürgeramt
gab es, aber kein Ordnungsamt. Neue eigene Resource `ordnungsamt_plus`
(`resources/[fraktionen]/ordnungsamt_plus`), alles SQL in der einen
Datei `sql/eisenach_rp_komplett.sql`, Menüs dunkelblau-schwarz/orange:

- **Ordnungsamt-Fraktion** `ordnungsamt` nur per `/fraktion`
  (Bewerbung/Einladung, kein Jobcenter), 4 Ränge 15–34 Euro/Std. aus
  SQL, Dienst am Ordnungsamt Eisenach/Gotha, qbx-Jobs-Snippet ergänzt.
- **Ordnungs-Menü** `/ordnung` / `/ordnungsamt`: Meldung, meine
  Meldungen, Queue, Material und Bilanz.
- **Verstoß melden** `/ordnungmeldung [ART] TEXT`: Falschparken,
  Lärm, Müll, Markt/Gewerbe, Hund und Baustelle mit Verwarnungsgeld
  aus SQL, Leitstellen-Einsatz, Meldezettel-Item, `/meineordnung`.
- **Prüfung per Spieler-Job:** Kein NPC. `/ordnungqueue`,
  `/ordnungannehmen ID`, `/ordnungerledigen ID` nur Ordnungsamt im
  Dienst und nur vor Ort, Stadt-Prämie nur Spielgeld, Anteil an
  Spieler, Rest aufs Ordnungsamt-Konto, Melder wird informiert und
  bekommt Ordnungs-Nachweis, `/ordnungbilanz`.
- **Material:** `/ordnungmaterial` nur am Ordnungsamt mit
  Gewichtsbeschränkung, Items Ordnungsamt-Ausweis/Meldezettel/
  Knöllchenblock/Nachweis/Lärmmessgerät mit Bildern im Inventar.

## v27 Pflege Plus: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“
(ohne UE5, nur FiveM). Selbst gefundene Lücke: Rettungsdienst und
Gesundheit gab es, aber kein Seniorenheim/Pflegedienst. Neue eigene
Resource `pflege_plus` (`resources/[fraktionen]/pflege_plus`), alles
SQL in der einen Datei `sql/eisenach_rp_komplett.sql`, Menüs
dunkelblau-schwarz/orange:

- **Pflege-Fraktion** `pflege` nur per `/fraktion` (Bewerbung/
  Einladung, kein Jobcenter), 4 Ränge 15–34 Euro/Std. aus SQL,
  Dienst am Seniorenheim Eisenach/Gotha, qbx-Jobs-Snippet ergänzt.
- **Pflege-Menü** `/pflege` / `/seniorenheim`: Anfrage, meine
  Anfragen, Queue, Material und Bilanz.
- **Pflegeanfrage** `/pflegeanfrage [ART] TEXT`: Betreuung,
  Einkaufshilfe, Begleitung, Hausbesuch, Essen und Mobilität mit
  Gebühr aus SQL, Leitstellen-Einsatz, Anfragezettel-Item,
  `/meinepflege`.
- **Betreuung per Spieler-Job:** Kein NPC. `/pflegequeue`,
  `/pflegeannehmen ID`, `/pflegeerledigen ID` nur Pflege im Dienst
  und nur vor Ort, Gebühr erst bei Betreuung vom Bürger, Anteil an
  Spieler, Rest aufs Pflege-Konto, Bürger wird informiert und
  bekommt Pflege-Nachweis, `/pflegebilanz`.
- **Material:** `/pflegematerial` nur am Seniorenheim mit
  Gewichtsbeschränkung, Items Pflege-Ausweis/Anfragezettel/
  Pflegeset/Pflege-Nachweis/Seniorenkarte mit Bildern im Inventar.

## v26 Bauhof Plus: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“
(ohne UE5, nur FiveM). Selbst gefundene Lücke: Müllabfuhr, Umwelt und
Stadtwerke gab es, aber keinen Bauhof für Straßenschäden. Neue eigene
Resource `bauhof_plus` (`resources/[jobs]/bauhof_plus`), alles SQL in
der einen Datei `sql/eisenach_rp_komplett.sql`, Menüs
dunkelblau-schwarz/orange:

- **Bauhof-Job** `bauhof` direkt im Jobcenter (`/jobcenter`), 4 Ränge
  15–33 Euro/Std. aus SQL, Dienst am Bauhof Eisenach/Gotha,
  qbx-Jobs-Snippet ergänzt.
- **Bauhof-Menü** `/bauhof`: Meldungen, Material, Queue, Winterdienst
  und Bilanz.
- **Straßenschaden melden** `/strassenschaden [ART] TEXT`: Schlagloch,
  Laterne, Graffiti, Spielplatz, Verkehrsschild und Winterdienst mit
  Belohnung aus SQL, Leitstellen-Einsatz, Meldezettel-Item,
  `/meinebauhofmeldungen`.
- **Reparaturen per Spieler-Job:** Kein NPC. `/bauhofqueue`,
  `/bauhofannehmen ID`, `/bauhofreparieren ID` nur Bauhof im Dienst
  und nur vor Ort, Anteil an Spieler, Rest aufs Bauhof-Konto,
  Melder wird informiert, `/bauhofbilanz`.
- **Material/Winterdienst:** `/bauhofmaterial` nur am Bauhof mit
  Gewichtsbeschränkung, `/winterdienst` nur im Dienst, Items
  Bauhof-Ausweis/Meldezettel/Material, Streusalz und Verkehrshütchen
  mit Bildern im Inventar.

## v25 Energie Plus: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“
(ohne UE5, nur FiveM). Selbst gefundene Lücke: Häuser, Bank und
Versicherungen gab es, aber keine Energie-Versorgung und keinen
Stadtwerke-Job. Neue eigene Resource `energie_plus`
(`resources/[core]/energie_plus`), alles SQL in der einen Datei
`sql/eisenach_rp_komplett.sql`, Menüs dunkelblau-schwarz/orange:

- **Stadtwerke-Job** `stadtwerke` direkt im Jobcenter (`/jobcenter`),
  4 Ränge 16–34 Euro/Std. aus SQL, Dienst an den Stadtwerken
  Eisenach/Gotha, qbx-Jobs-Snippet ergänzt.
- **Energie-Menü** `/energie` / `/stadtwerke`: Übersicht mit
  Verträgen, Zähler, Abschlag, Solar, Störung und Queue.
- **Verträge** `/stromvertrag [strom|wasser|gas]` nur an den
  Stadtwerken, Anschlussgebühr und Abschlag aus SQL, max. 4 aktive
  Verträge, Vertrags- und Zählerkarten-Item im Inventar,
  `/meinevertraege`, `/vertragkuendigen ID`.
- **Zählerstand** `/zaehlerstand [strom|wasser|gas]` mit Verbrauch
  und Pause aus SQL, **Abschlag** `/abschlag` für alle aktiven
  Verträge nur Spielgeld aufs Stadtwerke-Konto.
- **Solar** `/solar` installieren, `/solarertrag` Einspeisung nur
  Spielgeld mit Pause und Grenzen aus SQL, Solarmodul-Item.
- **Störungen per Spieler-Job:** `/stoerungmelden TEXT` legt Ticket
  + Leitstellen-Einsatz an und informiert Stadtwerke im Dienst.
  Kein NPC: `/energiequeue`, `/stoerungannehmen ID`,
  `/stoerungbeheben ID` nur vor Ort, Anteil an Spieler, Rest aufs
  Stadtwerke-Konto, Kunde wird informiert, `/energiebilanz`.

## v24 Umwelt Plus: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“
(ohne UE5, nur FiveM). Selbst gefundene Lücke: Müllabfuhr als Job gab
es, aber kein Umwelt-System für Spieler. Neue eigene Resource
`umwelt_plus` (`resources/[core]/umwelt_plus`), alles SQL in der
einen Datei `sql/eisenach_rp_komplett.sql`, Menüs
dunkelblau-schwarz/orange:

- **Audit + Inventar:** Vollständiger Audit (SQL/Items/Bilder/Menüs/
  Commands/Events/Jobs/ACE/Abhängigkeiten/custom.cfg/Manifeste).
  Behoben: Job-Name `feuerwehr` in einsatz_plus + Auftrags-Seed,
  Brand-Alarm an Leitstelle/Divera/E57 verdrahtet, Menü-Kategorie
  `job`, Staplerschein als echtes Item mit Bild (Kurs gibt es aus),
  ox-Items-Snippet aus SQL neu erzeugt (alle Items).
- **Eigenes Inventar F2** `/inventar`: Menü dunkel/orange,
  ox_inventory-Anbindung (`/inventarox`), alle Dokumente/
  Zertifikate/Staplerschein/Rezepte/Impfpass als echte Items mit
  Bild, Gewicht und Stack, `/itemnutzen`, `/itemzeigen ID ITEM`,
  `/itemgeben ID ITEM`, `/itemwegwerfen ITEM` (Dokumente geschützt),
  Hotbar `/hotbar`, Lager getrennt: `/meinlager`, Hauslager
  `/lager`, `/fahrzeuglager KENNZEICHEN`, SQL-Log.
- **Gewichtsbeschränkung:** Max-Gewicht aus SQL (30 kg), Anzeige
  aktuell/max, Warnung ab 90 % und bei voll, schwere Items
  blockieren Aufnahme/Geben, Rucksack +15 kg und Tasche +8 kg als
  Item erhöhen das Limit, Lager mit eigenem Limit.
- **Korrektur Gesundheit:** Keine automatische Behandlung und kein
  NPC-Arzt. Patienten stellen Anfrage/Termin (`/gesundheit`,
  `/arzttermin`, `/untersuchung`, `/impfung`, `/blutspende`,
  `/rezept`, `/krankmeldung`), Rettungsdienst-Spieler im Dienst
  nehmen aus der Warteschlange an (`/rettungsqueue`,
  `/patientannehmen ID`) und behandeln vor Ort (`/behandeln ID`,
  `/untersuchung ID`, `/impfung ID ART`, `/blutspende ID`,
  `/rezept ID`, `/krankmeldung ID TAGE`). Leitstelle + Divera-Melder
  an Rettungsdienst, Bezahlung erst bei Behandlung nur Spielgeld,
  Anteil an behandelnden Spieler, Rest aufs Fraktionskonto
  (`/rettungsbilanz`). Kein Rettungsdienst da: Anfrage bleibt in
  Warteschlange, nur Notfall-Hinweis 112.
- **Umwelt** `/umwelt`: Sammelstellen, Pfandautomaten und
  Recyclinghöfe Eisenach/Gotha, Übersicht mit allen Funktionen.
- **Sammeln** `/sammeln`: Pfandflaschen, Altglas, Altpapier,
  Altmetall und Elektroschrott nach Gewicht aus SQL, Pause aus SQL.
- **Pfand** `/pfand`, **Recycling** `/recycling`: Abgabe und Verkauf
  nur gegen Spielgeld, Grenzen und Preise aus SQL.
- **Sperrmüll** `/sperrmuell`, `/sperrmuell buchen`,
  `/sperrmuell absagen ID`: Termin mit Gebühr und Wartezeit aus SQL.
- **Stadtputz** `/stadtputz`, **Umweltbilanz** `/umweltbilanz`:
  Belohnung nur Spielgeld, Punkte und Stufe aus SQL.
- **Müllmeldung** `/muellmelden TEXT`: illegale Ablagerung an
  Polizei/Ordnungsamt per Leitstelle, Pause aus SQL.

## v23 Gesundheit Plus: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“
(ohne UE5, nur FiveM). Selbst gefundene Lücke: Rettungsdienst und
Patientenakte gab es, aber keine Vorsorge mit Arzttermin, Impfung,
Blutspende, Rezept und Apotheke. Neue eigene Resource
`gesundheit_plus` (`resources/[core]/gesundheit_plus`), alles SQL in
der einen Datei `sql/eisenach_rp_komplett.sql`, Menüs
dunkelblau-schwarz/orange:

- **Gesundheit** `/gesundheit`: Klinikum und Apotheke Eisenach/Gotha,
  Übersicht mit Termin, Untersuchung, Impfung, Blutspende, Rezept.
- **Arzttermin** `/arzttermin [LEISTUNG]`, `/meinetermine`,
  `/terminabsagen ID`: Vorsorge, Zahnarzt, Augenarzt, Impfberatung,
  Blutwerte und Rücken/Physio mit Gebühr und Wartezeit aus SQL,
  maximal 3 offene Termine, nur Spielgeld.
- **Untersuchung** `/untersuchung`, **Impfung**
  `/impfung grippe|tetanus|corona|zecken`, **Impfpass** `/impfpass`:
  nur am Klinikum, Gebühr und Pause aus SQL, Eintrag in der Akte.
- **Blutspende** `/blutspende`: Pause und Aufwandsentschädigung nur
  Spielgeld aus SQL.
- **Rezept** `/rezept` nach Untersuchung, **Apotheke** `/apotheke`,
  **Medikament** `/medikament` nur mit gültigem Rezept, Rezept wird
  eingelöst.
- **Krankmeldung** `/krankmeldung [TAGE]`, **Gesundheitsakte**
  `/gesundheitsakte [ID]` in der Nähe zeigen.
- 7 neue Items mit Bildern, Handy-Apps Gesundheit/Arzttermin,
  F1-Menüpunkte, Registry 57.

## v22 Bildung Plus: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“
(ohne UE5, nur FiveM). Selbst gefundene Lücke: Es gab Jobs und
Fahrschule, aber keine Bildung mit Kursen, Lektionen, Prüfung und
Zertifikaten. Neue eigene Resource `bildung_plus`
(`resources/[core]/bildung_plus`), alles SQL in der einen Datei
`sql/eisenach_rp_komplett.sql`, Menüs dunkelblau-schwarz/orange:

- **Bildung** `/bildung`: Volkshochschule Eisenach und Gotha,
  Übersicht mit Kursen, Fortschritt, Lektion, Prüfung, Zertifikaten.
- **Kurse** `/kurse`, `/kurseinschreiben [KURS]`: Erste Hilfe,
  Staplerschein, EDV, Englisch A2, Buchhaltung, Handwerk,
  Gastronomie und Sicherheit/Recht mit Gebühr nur Spielgeld,
  maximal 3 aktive Kurse aus SQL.
- **Lektion** `/lektion [KURS]`, `/meinekurse`: Lektionen nur am
  Kursort, Lernpause und Fortschritt aus SQL.
- **Prüfung** `/kurspruefung [KURS]`: nach allen Lektionen,
  Bestehensquote, Note, Förderung nur Spielgeld und Zertifikat
  mit Nummer aus SQL; Wiederholung nach Pause möglich.
- **Zertifikate** `/zertifikate`, `/zertifikatzeigen ID` in der
  Nähe, **Abbruch** `/kursabbruch KURS`.
- 4 neue Items mit Bildern, Handy-Apps Bildung/Zertifikate,
  F1-Menüpunkte, Registry 56.

## v21 Bürgeramt Plus: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“
(ohne UE5, nur FiveM). Selbst gefundene Lücke: Der Personalausweis war
nur ein Item, es gab kein Bürgeramt mit Antrag, Termin, Verlust oder
Prüfung. Neue eigene Resource `buergeramt_plus`
(`resources/[core]/buergeramt_plus`), alles SQL in der einen Datei
`sql/eisenach_rp_komplett.sql`, Menüs dunkelblau-schwarz/orange:

- **Bürgeramt** `/buergeramt`: Rathaus Eisenach und Gotha, Übersicht mit
  Dokumenten, Antrag, Abholung, Termin, Verlust und Notfallkontakt.
- **Dokumente** `/dokumente`, `/dokumentantrag [ART]`,
  `/dokumentabholen`: Personalausweis, vorläufiger Ausweis, Reisepass,
  Meldebescheinigung, Führungszeugnis und Geburtsurkunde mit Gebühr nur
  Spielgeld, Bearbeitungszeit, Dokumentennummer und Gültigkeit aus SQL.
- **Verlust** `/dokumentverlust ART`: Dokument wird gesperrt,
  Verlustmeldung geht an die Polizei-Leitstelle.
- **Zeigen/Prüfen** `/dokumentzeigen ID` in der Nähe,
  `/dokumentpruefen ID` nur Polizei/Gericht/Admin.
- **Termin** `/buergertermin [ART|absagen]` und **Notfallkontakt**
  `/notfallkontakt [NAME TELEFON]`, alles SQL.
- 5 neue Items mit Bildern, Handy-Apps Bürgeramt/Dokumente,
  F1-Menüpunkte, Registry 55.

## v20 Sozial Plus + Unwetter/Katastrophen: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“ plus
„Wetter auch starke Unwetter und Katastrophen hinzufügen“ (ohne UE5, nur
FiveM). Selbst gefundene Lücken: kein Freunde-/Ruf-System und nur normales
Wetter. Neue eigene Resources `sozial_plus`
(`resources/[spieler]/sozial_plus`) und `unwetter_katastrophen`
(`resources/[core]/unwetter_katastrophen`), alles SQL in der einen Datei
`sql/eisenach_rp_komplett.sql`, Menüs dunkelblau-schwarz/orange:

- **Sozial** `/sozial`, `/freunde`, `/freund ID`, `/freundannehmen`,
  `/freundablehnen`, `/freundentfernen`, `/blockieren`, `/entblocken`,
  `/blockliste`: Freundschaftsanfragen, Online-Anzeige, Blockieren.
- **Ruf** `/ruf ID GRUND` (in der Nähe, einmal pro Tag je Spieler),
  `/meinruf`; **Status/Stimmung** `/status TEXT`, `/stimmung`;
  **Geschenk** `/geschenk ID BETRAG` nur Spielgeld, Limit aus SQL.
- **Unwetter/Katastrophen** `/unwetter`, `/unwetterlage`, `/warnstufe`,
  `/sperren`, `/evakuieren`, `/schadenmelden`: Sturm, Orkan, Starkregen,
  Hagel, Gewitter, Schneechaos, Hochwasser, Erdrutsch, Waldbrand-Gefahr
  und Stromausfall mit Warnstufen 1–5, Sirenen-/Handy-Warnung an alle,
  Einsätzen für Feuerwehr/Rettung/Polizei in der Leitstelle,
  Straßensperren, Schäden und Evakuierung zum Sammelpunkt, alles SQL.
- Admin `/katastrophe ART [eisenach|gotha|alle]`, `/katastropheende`,
  `/unwetterwarnung TEXT`; automatisches Ende nach SQL-Dauer,
  Zufalls-Unwetter per SQL-Setting abschaltbar (Standard aus).
- 6 neue Items mit Bildern, Handy-Apps Sozial/Unwetter-Warnung,
  Registry 54.

## v19 Stadt-Dynamik: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter“
(ohne UE5, nur FiveM). Selbst gefundene Lücke: Wetter war nur Admin-Befehl,
Preise waren starr, Verkehr immer gleich. Neue eigene Resource
`stadt_dynamik` (`resources/[core]/stadt_dynamik`), alles SQL in der einen
Datei `sql/eisenach_rp_komplett.sql`, Menüs dunkelblau-schwarz/orange:

- **Stadtlage** `/stadtlage`: Wetter, Verkehr, Marktpreise und Preisalarme
  in einem Menü, auch als Handy-App und F1-Menüpunkt.
- **Wetterwechsel + Vorhersage** `/stadtwetter`: Wetterarten mit Gewicht,
  Temperatur, Wind und Regenwahrscheinlichkeit aus SQL; Wechsel alle
  30 Minuten (SQL-Setting), für alle Spieler gleich, Admin `/wetterwechsel`.
- **Verkehrslage** `/verkehrslage`: ruhig/normal/belebt/Stoßzeit aus SQL,
  Fahrzeug- und Fußgänger-Dichte wird clientseitig angewendet.
- **Dynamische Marktpreise** `/marktpreise`: Preise bewegen sich je Update
  begrenzt (60–160 Prozent vom Basispreis, SQL-Settings), mit Trend und
  Nachfrage-Anzeige, nur Spielgeld.
- **Preisalarm** `/preisalarm ITEM_KEY ZIELPREIS`, `/preisalarm liste`,
  `/preisalarm loeschen ID`: serverseitig geprüft, Limit aus SQL,
  Benachrichtigung einmalig bei erreichtem Zielpreis.
- Admin `/stadtupdate` würfelt Wetter/Verkehr und Preise sofort neu.
- 3 neue Items mit Bildern (Wetterstation, Marktpreis-Tafel,
  Preisalarm-Glocke), Handy-Apps Stadtlage/Marktpreise, Registry 52.

## v18 Start & Hilfe: selbst Arbeit gesucht

Daniel: „Wenn was fertig ist suche dir selbst Arbeit und baue weiter.“
Selbst gefundene Lücke: Es gab noch kein Onboarding, Hilfe-Center,
Spieler-Einstellungen oder Feedback-System. Neue eigene Resource
`start_hilfe` (`resources/[spieler]/start_hilfe`), alles SQL in der einen
Datei `sql/eisenach_rp_komplett.sql`, Menüs dunkelblau-schwarz/orange:

- **Startmenü** `/startmenu`: Willkommen, Tutorial-Stand, Hilfe, F1,
  Tagesbonus, Spielzeit, Einstellungen, Feedback an einem Ort.
- **Tutorial Erste Schritte** `/tutorial` / `/ersteschritte`: 10 Schritte
  der Reihe nach (Willkommen, Charakter, Handy/SIM, Konto/EC, Jobcenter,
  erste Schicht, Stadt, Haus, Notruf, F1-Menü), Belohnung nur einmal
  als Spielgeld aufs Konto, Fortschritt in SQL.
- **Hilfe-Center** `/hilfecenter [SUCHE]`: 18 Artikel aus SQL (Start, Job,
  Handy, Notruf, Bank/Schufa, Haus, Auto, Polizei, Feuerwehr, Gotha,
  Crime, Mining, Feedback, Bonus, Einstellungen).
- **Spieler-Einstellungen** `/einstellungen [KEY WERT]`: HUD, Hinweise,
  Sounds, Menü-Farbe, HUD-Größe, Chat – nur erlaubte Werte aus SQL.
- **Feedback/Bugmelden** `/feedback TEXT`, `/bugmelden TEXT` mit
  Stunden-Limit aus SQL; Team `/feedbackliste`, Admin `/feedbackfertig ID`.
- **Spielzeit** `/spielzeit` / `/spielzeit abholen`: Minuten serverseitig
  gezählt, Meilensteine 1–100 Stunden, Bonus nur einmal, nur Spielgeld.
- **Tagesbonus** `/tagesbonus`: einmal pro Tag, Streak-Bonus mit Cap aus SQL.
- 3 neue Items mit Bildern (Stadtplan Eisenach, Willkommensheft,
  Spielzeit-Medaille), Handy-Apps Hilfe/Erste Schritte, Menüpunkte im F1.
- **Bugfix selbst gefunden:** 4 fxmanifests hatten `fx_version '10.0.0'`
  statt `cerulean` (ki_assistent, animationen, menues, eisenach_maps) –
  repariert, alle 51 Resources jetzt `cerulean`.

## v17 Menüs überall: alle Funktionen per Menü

Daniel: „Füge überall Funktionen hinzu mit Menüs, selbständig erweitern.“
Die Resource `menues` ist jetzt die zentrale Oberfläche, alles SQL in der
einen Datei `sql/eisenach_rp_komplett.sql`, dunkelblau-schwarz mit Orange:

- **F1 Hauptmenü** mit 20 Kategorien aus `rp_menu_categories`: Hauptmenü,
  Favoriten, Verlauf, Polizei, Feuerwehr, Rettung, Gericht, Fraktion, Jobs,
  Handy, Bank, Häuser, Fahrzeuge, Admin, Crime, Stadt, Freizeit, Inventar,
  Charakter, Emotes.
- **Über 330 Menüpunkte** in `rp_menu_items`: jede Funktion ist per Menü
  erreichbar (Leitstelle 110, MDT, E57/Divera, Gericht, alle Jobs inkl.
  Opel/Mining, Handy/SIM, Bank/Schufa, alle Häuser kaufbar, Fahrzeuge,
  Admin Plus, Crime, Stadtleben, Freizeit, Inventar, Charakter).
- **Suche** im Menü (Titel, Beschreibung, Befehl) oder `/menuesuche TEXT`,
  **Favoriten** per ★ (`rp_menu_favorites`, `/favoriten`), **Verlauf**
  zuletzt genutzt (`rp_menu_history`, `/menueverlauf`, Limit in SQL).
- **Direkt-Menüs:** `/polizeimenu`, `/feuerwehrmenu`, `/rettungsmenu`,
  `/gerichtsmenu`, `/fraktionsmenu`, `/jobmenu`, `/handymenu`, `/hausmenu`,
  `/crimemenu`, `/stadtmenu`, `/freizeitmenu`, `/inventarmenu`,
  `/charaktermenu`, `/emotemenu`, `/adminmenu`, `/bereich KATEGORIE`.
- **ox_target / [E]** an Orten aus `rp_menu_targets` (Polizei, Klinikum,
  Rathaus, Jobcenter, Handyladen, Autohaus, Makler, Bahnhof) öffnet das
  passende Bereichs-Menü; ohne ox_target läuft der [E]-Fallback.
- Tastatur: Pfeile + Enter, ESC schließt, Doppelklick öffnet.

## v16 Live-Test-Vorbereitung: Systemcheck + Anleitungen

Neue eigene Resource `system_check` (`resources/[core]/system_check`),
alles SQL in der einen Datei `sql/eisenach_rp_komplett.sql`:

- `/systemcheck` (Admin+): Datenbank-Diagnose gegen Mindestwerte aus
  `rp_system_checks` (Tabellen, Items, Häuser, Jobs, Orte, Settings,
  Resources, Aktivitäten), Ergebnis in `rp_system_check_runs` gespeichert,
  Rate-Limit, auch in der Serverkonsole nutzbar.
- `/dbstatus` (Team): rp-Tabellen, Migrationen (letzte Version),
  Charaktere, Spieler online, letzter Systemcheck.
- `/livetest` (Team): 18 Schritte aus `rp_livetest_steps` (Installation,
  Login/HUD, Handy/SIM, Bank, Jobs/Fraktionen, Opel, 110/MDT, E57/Divera,
  Haus, Fahrzeug, Gotha, Crime/NPC-Zeugen, Admin-ACE, Items, Mining,
  Backup); abhaken `/livetest fertig STEP_KEY` (Admin+), Fortschritt in
  `rp_livetest_progress`, Reset nur Owner.
- `/backupinfo` (Admin+): Backup-/Update-Ablauf ohne Secrets.
- Neue Anleitungen: [INSTALLATION.md](INSTALLATION.md) (Windows Schritt
  für Schritt: MariaDB, eine SQL, txAdmin/QBox, custom.cfg, erster Start)
  und [FEHLERBEHEBUNG.md](FEHLERBEHEBUNG.md) (Symptome → Prüfung).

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


**100% Selfmade:** Alle eigenen Resources in den Kategorie-Ordnern, das SQL-Schema mit Seeds,
alle deutschen Texte, Item-Bilder und das Logo sind eigenständig von uns
erstellt – keine kopierten, geleakten oder gekauften Scripts und keine
fremden Code-Snippets. QBox (`qbx_core`), `ox_lib`, `oxmysql` und
`ox_inventory` sind nur Standard-Framework-Abhängigkeiten, die Daniel selbst
per txAdmin-Rezept installiert; sie gehören nicht zu unserem Script. Die
Dateien in `snippets/` sind nur unsere eigenen Datenlisten (Jobs/Items aus
SQL) in dem Format, das diese Frameworks erwarten.

**v6: Fraktionen vs. Jobcenter + Manifest** – Staatliche Fraktionen
(Polizei Eisenach, Rettungsdienst St. Georg Klinikum, Feuerwehr Eisenach,
Amtsgericht Eisenach, Immobilien Eisenach/Makler, Eisenach Presse) gibt es
nicht mehr im Jobcenter: Beitritt nur per `/fraktion` mit Bewerbung an die
Leitung, Einladung durch den Boss oder Admin (`/setjobadmin`). Normale Jobs
(Opel-Werk, Werkstatt, Müllabfuhr, Taxi, Stadtverkehr/Bus, Paketdienst,
Lieferfahrer, Tankstelle & Shop) nimmt man direkt im Jobcenter an
(`/jobcenter`, auch Außenstelle Gotha). Der Beitrittsweg steht in
`rp_jobs.join_type`, Bewerbungen/Einladungen/Verlauf in
`rp_faction_applications`, `rp_faction_invites`, `rp_faction_history`.
Dazu `MANIFEST.md` mit Leitprinzipien und Ideen-/Roadmap-Liste.
**Design (Daniels Vorgabe):** HUD viel kleiner, oben rechts, modern und
schlicht in Grün/Gold (Bargeld, Konto, Job, Hunger/Durst/Stress als schmale
Balken), Menüs modern und schlicht; `/hud` oder F9 blendet das HUD aus.
Handy und Charakter nur auf Aufruf: **Handy Taste I** (ESC schließt),
**Charakter F5** (`/charakter`), **Inventar F2** (`/inventar`), Items F6.
Dauerhaft sichtbar ist nur das kleine HUD. Tasten in `rp_settings`
(`key_handy`/`key_charakter`/`key_inventar`/`key_hud`/`key_items`).
**Handy + SIM:** Echte Modelle im Handyladen Eisenach (`/handyladen`):
Nokia G42 (Start-Handy, 179 €), Samsung Galaxy A55 (379 €), Motorola Edge 50
(449 €), Google Pixel 9 (649 €), Xiaomi 14 (699 €), Samsung Galaxy S24
(699 €), OnePlus 12 (699 €), Huawei Pura 70 (749 €), iPhone 15 (749 €),
iPhone 16 (949 €) – mit Farbe, Speicher, Kamera, Akku, eigenem Klingelton
und eigenem generischem SVG-Bild ohne Marken-Logos. SIM-Anbieter: Telekom,
Vodafone, O2, 1&1, Aldi Talk, Lidl Connect, Congstar, Blau, Simyo, Freenet
– Prepaid (z. B. 9,99 € mit 10 € Guthaben) und Vertrag (17,99–59,99 €/Monat),
mit Vorwahl, Daten, Minuten/SMS und Empfang in Eisenach. Ohne SIM keine
Anrufe/SMS, Notruf 110/112 immer; Prepaid aufladen 10/20/50 €; Vertrag
monatliche Abbuchung, sonst Sperrung; Rufnummernmitnahme möglich.

**v5: Gotha als zweite Stadt** – Eisenach bleibt Hauptstadt, Gotha kommt als
zweite Stadt dazu (thematisch auf der GTA-Karte im Gebiet Sandy Shores/Blaine
County platziert, Orte umbenannt, keine echte Gotha-Karte): Schloss
Friedenstein, Hauptmarkt, Bahnhof Gotha, Polizeiinspektion Gotha als
Außenstelle, Helios Klinikum Gotha, Rathaus, Thüringerwaldbahn-Haltestelle,
Jobcenter-Außenstelle, Autohaus/Werkstatt, Garagen, Shops/Tankstelle,
Sparkasse, Kleidung und Immobilien Gotha. Dazu 24 kaufbare Gothaer Häuser
(gesamt 88, alle Häuser kaufbar inkl. `/hauskauf` in Gotha), Bus/Taxi/
Thüringerwaldbahn als SQL-Linien (`/verbindung`, Fahrkarte als Item mit Bild),
Leitstellen-Zuständigkeit je Stadt (110/112 aus Gotha an Polizeiinspektion/
Helios Klinikum Gotha, mit Stadtangabe im Einsatz) und `/stadt` bzw. `/gotha`
als Menü mit Wegpunkten. Alles in SQL (`rp_cities`, `rp_city_services`,
`rp_transport_routes`, `rp_transport_trips`, `city_key` an Orten/Häusern/
Einsätzen), `/dbreload` lädt neue Stadt-Daten.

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
| 1 Grund | Projektstruktur, SQL-Schema (124 Tabellen), Seed-Daten, Migrationen | `sql/eisenach_rp_komplett.sql`, `sql/eisenach_rp_komplett.sql`, `sql/eisenach_rp_komplett.sql`, `sql/eisenach_rp_komplett.sql`, `sql/eisenach_rp_komplett.sql`, `sql/eisenach_rp_komplett.sql`, `sql/eisenach_rp_komplett.sql`, `config/custom.cfg`, `MANIFEST.md` |
| 10 Gotha (v5) | Zweite Stadt Gotha: 24 Orte/Dienstpunkte, 24 kaufbare Häuser, Bus/Taxi/Thüringerwaldbahn, Leitstelle je Stadt, `/stadt` `/gotha` `/verbindung` | `core`, `polizei`, `haeuser`, `jobcenter`, `fahrzeuge`, `datenbank` |
| 2 Core | Login/Charakter/Konto in SQL, Bedürfnisse, HUD, Regeln/Hilfe, Eisenach-Orte, Loadscreen + Logo | `core`, `loadscreen` |
| 3 Spieler | Handy (Nummer/Kontakte/SMS), Bank/ATM, Shops/Tankstelle, Fahrschule/TÜV, Kleidung/Outfits, Skills/Zweitjob | `handy` |
| 4 Jobs | 14 Jobs: Fraktionen nur per `/fraktion` (Bewerbung/Einladung), Jobcenter-Jobs direkt, Dienst, Ränge, Gehälter, Aufgaben, Boss-Menü, Bußgeld, Heilen, Opel-Produktionskette | `jobcenter` |
| 11 Fraktionen/Jobcenter (v6) | `/fraktion` Bewerbung/Einladung/Leitung entscheidet, `/jobcenter` Direkt-Jobs, Verlauf in SQL, `MANIFEST.md` | `jobcenter`, `sql/eisenach_rp_komplett.sql` |
| 5 Admin | Rollen Owner/Admin/Mod/Support, Teleport/NoClip/Heal/Revive, Geldlimits, Kick/Ban/Warn (SQL), Jail, Reports mit Priorität, Admin-Notizen, Whitelist, Logging | `admin` |
| 6 Fahrzeuge & Häuser | Autohaus/Garagen/Abschlepphof/Schlüssel/Verbrauch; **alle Häuser kaufbar** (64er-Katalog + `/hauskauf` an jedem Wohnhaus), Raten/Schlüssel/Weiterverkauf, Innenraum/Lager/Kleiderschrank/Möbel | `fahrzeuge`, `haeuser` |
| 7 Behörden | Leitstelle 110/112 mit Handy-Anrufen an die Polizei, Leitstelle im Handy übernehmen/abgeben, Klingel-UI/Timeout/Besetzt-Schutz, Einsätze/Einheiten, MDT, Beweise/Gericht/Haft/Kaution | `polizei` |
| 9 Items & Datenbank | 48 Items mit SVG-Bildern (`/items`, F6), zentrale DB-Zentrale mit Cache und `/dbreload` | `items`, `datenbank` |
| 8 Wirtschaft & Stadt | Firmen/Lieferkette/Buchungen, Pacht, Marktplatz, Kleinanzeigen/Stadtnews, Gastronomie, Weihnachtsmarkt, sechs Tagesaufgaben/Erfolgspunkte, Haustiere, Crafting | `firmen` |

## Installation Schritt für Schritt

1. **MariaDB installieren** (mindestens 10.9, empfohlen 12.3 LTS). Kein XAMPP, kein MySQL.
   Datenbank `eisenach_rp` und einen Benutzer anlegen.
2. **Eine SQL importieren** – nur diese eine Datei (v11, alle Stufen 01-13,
   154 Tabellen, Seeds: 15 Jobs, 120 Häuser, 107 Items mit Bildern, Orte,
   Aktivitäten, Einstellungen, Registry; erneuter Import idempotent):
   - `sql/eisenach_rp_komplett.sql`
   Import z. B. mit HeidiSQL/phpMyAdmin oder:
   `mysql -u BENUTZER -p eisenach_rp < sql/eisenach_rp_komplett.sql`
   Alte Einzeldateien und Archive werden gelöscht (GitHub-Cleanup-Regel).
3. **txAdmin + QBox-Rezept**: FXServer starten, txAdmin einrichten, eigenes
   Cfx.re-Lizenzkey von portal.cfx.re eintragen (niemals in den Chat schreiben),
   „Popular Recipes → QBox Framework“ ausführen, MariaDB-Daten eintragen.
4. **Dieses Paket kopieren**: Kategorie-Ordner `resources/[core]`, `resources/[fraktionen]`, `resources/[jobs]` usw. in den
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

## Tabellen-Übersicht (94)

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
v5 (Gotha): `rp_cities`, `rp_city_services`, `rp_transport_routes`,
`rp_transport_trips` (+ `city_key` an `rp_locations`, `rp_houses`,
`rp_house_requests`, `rp_dispatch_calls`)
v6 (Fraktionen/Jobcenter): `rp_faction_applications`, `rp_faction_invites`,
`rp_faction_history` (+ `join_type`/`description`/`sort_order` an `rp_jobs`)
v6 Design/Handy/SIM: `rp_phone_models`, `rp_sim_providers`, `rp_sim_plans`,
`rp_player_sims` (+ `phone_model`/`phone_battery` an `rp_characters`)

## Wichtigste Befehle

Spieler: `/items /iteminfo /hilfe /regeln /hud /konto /einzahlen /abheben /ueberweisen /handy
/sms /posteingang /anrufen /110 /112 /essen /trinken /fahrschule /tuev
/lizenzen /outfit /skills /zweitjob /apps /orte /stadt /gotha /verbindung`
Jobs: `/jobcenter /arbeitsagentur /fraktion /fraktionen /handyladen /sim /charakter /inventar /dienst /arbeit /jobhilfe /kuendigen /bossmenu /opel /produktion /opelstatus /schichtziel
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

- [ ] Stufe 1: SQL-Import ohne Fehler, 124 Tabellen, Seed sichtbar (88 Häuser inkl. 24 Gotha, Möbel, Großhandel, 104 Items, 37 Aktivitäten, 7 Opel-Stationen, 2 Städte, 10 Handy-Modelle, 10 SIM-Anbieter).
- [ ] Stufe 2: Login legt Spieler/Charakter/Konto/Bedürfnisse in SQL an, HUD zeigt Geld/Hunger.
- [ ] Stufe 3: Shop-Kauf, Einzahlung, SMS, Führerschein – Einträge in SQL prüfen.
- [ ] Stufe 4: Job annehmen, Dienst am Arbeitsort, Aufgabe, Gehalt nach 15 Min.
- [ ] Stufe 5: Admin-Befehle nur mit ACE, Ban/Warn/Report in SQL.
- [ ] Stufe 6: Fahrzeug kaufen/ausparken, Haus kaufen (Anzahlung + Raten), `/hauskauf` an freiem Haus.
- [ ] Stufe 7: Polizei `/leitstelle uebernehmen`, Bürger `/110`, Anruf kommt an, `/annehmen`, Einsatz annehmen.
- [ ] Stufe 8: Firma gründen, Pacht, Marktplatz-Kauf, Weihnachtsmarkt, Haustier, Crafting.
- [ ] Stufe 9: `/items` zeigt alle 48 Items mit Bildern, Suche/Kategorien gehen; Wert in `rp_settings` ändern, `/dbreload`, Änderung wirkt.
- [ ] Stufe 10 (v4): Opel-Job + `/dienst` am Werk, `/opel` zeigt 7 Stationen, Kette der Reihe nach, Auslieferungsfahrt, Schichtbonus; `/fahrzeugmenu`, `/mdt` Menü.
- [ ] Stufe 11 (v5): `/gotha` zeigt Gothaer Orte mit Wegpunkten, Bus Eisenach Bahnhof → Gotha mit `/verbindung` (Fahrkarte oder Bargeld), `/haeuserliste gotha` zeigt 24 kaufbare Häuser, `/110` in Gotha meldet Polizeiinspektion Gotha.
- [ ] Stufe 12 (v6): `/jobcenter` zeigt nur Opel/Werkstatt/Müll/Taxi/Bus/Paket/Lieferfahrer/Shop; `/fraktion` Bewerbung an Polizei senden, Leitung nimmt an (niedrigster Rang), Einladung annehmen/ablehnen, Verlauf sichtbar.

## Ehrliche Grenzen

- Kein Live-Test ohne Daniels Host/Cfx.re-Schlüssel und MariaDB – Syntax- und
  Strukturprüfung ist erfolgt, der echte Login-Test steht aus.
- Häuser sind Kaufpunkte/Adressen auf der GTA-Karte (Eisenach-Thema). Der
  betretbare Innenraum ist generisch mit Routing-Bucket je Haus, kein MLO.
- Handy-Anrufe steuern Klingeln/Annehmen/Auflegen; die Sprache läuft über den
  FiveM-Voice-Chat.
- Orte sind thematisch auf der GTA-Karte platziert (Eisenach: Los Santos,
  Gotha: Sandy Shores/Blaine County), keine echte Eisenach-/Gotha-Karte.
  3–5 Städte plus Dörfer sind auf dieser Karte sinnvoll; Eisenach ist
  Hauptstadt, Gotha die zweite Stadt.
- 100% Selfmade: nur eigenständig programmiert; Vorbilder großer Server nur
  als Funktions-Ideen, kein fremder Code kopiert, keine geleakten/gekauften
  Scripts. QBox/ox_lib/oxmysql/ox_inventory sind nur Framework-Abhängigkeiten
  aus dem offiziellen txAdmin-Rezept und werden von Daniel selbst installiert.


## Update auf v2

1. Server stoppen und Datenbank sichern.
2. Nur `sql/eisenach_rp_komplett.sql` importieren (10 neue Tabellen, neue Spalten/Indizes, Seeds für Möbel, Großhandel und Tagesaufgaben).
3. `resources/`, `config/custom.cfg`, README und Checkliste durch die v2-Dateien ersetzen.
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
| Städte (Name, Zentrum, Radius, Hauptstadt) | `rp_cities` | `UPDATE rp_cities SET radius=1200 WHERE city_key='gotha';` |
| Gothaer/Eisenacher Orte + Stadtzuordnung | `rp_locations` (`city_key`) | neuen Ort einfügen, `city_key='gotha'`, `/dbreload` |
| Leitstellen-Zuständigkeit je Stadt | `rp_city_services` | Label der Gothaer Polizei/Rettung ändern |
| Bus/Taxi/Thüringerwaldbahn-Linien | `rp_transport_routes` | `UPDATE rp_transport_routes SET price=15 WHERE route_key='bus_eisenach_gotha';` |
| Fahrten-Protokoll | `rp_transport_trips` | nur Anzeige/Auswertung |

Neues Item anlegen: Zeile in `rp_items` einfügen, Bild als
`resources/items/html/images/<item_key>.svg` ablegen
(Pfad in `rp_items.image` eintragen), `/dbreload`. Für ox_inventory
zusätzlich Eintrag aus `snippets/ox-items-snippet.lua` übernehmen und
das SVG nach `ox_inventory/web/images/<item_key>.svg` kopieren –
ox_inventory zeigt dann dasselbe Bild im Inventar. Das Snippet wird
aus `rp_items` abgeleitet; maßgeblich ist immer die Datenbank.

## Update auf v3

1. Server stoppen, Datenbank sichern.
2. Nur `sql/eisenach_rp_komplett.sql` importieren (14 neue Tabellen,
   48 Items mit Bildpfaden, alle Einstellungen/Orte/Texte/Kataloge).
3. `resources/` (neu: `datenbank`, `items` mit
   48 Item-Bildern), `config/custom.cfg`, README, Checkliste ersetzen.
4. Server starten, Konsole: `[datenbank] Spieldaten aus SQL geladen`.
5. Im Spiel `/items` (oder F6) prüfen, danach `/dbreload` testen.


## Opel-Werk: So läuft die Produktionskette

1. Job **Opel-Werk Eisenach** im Jobcenter annehmen, am Werk `/dienst`.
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
2. Nur `sql/eisenach_rp_komplett.sql` importieren (6 neue Tabellen, 83 gesamt,
   7 Opel-Stationen, neue Einstellungen/Texte).
3. `resources/`, `config/custom.cfg`, README, Checkliste ersetzen.
4. Server starten, Opel-Job testen: `/dienst` am Werk, `/opel`, erste Station.
5. `/fahrzeugmenu` und als Polizei `/mdt` (Menü) prüfen.


## Gotha: So läuft die zweite Stadt

1. `/stadt` zeigt Eisenach (Hauptstadt) und Gotha mit allen Orten,
   `/gotha` nur Gotha – Ort antippen setzt den Wegpunkt.
2. **Verbindung:** Am Bahnhof Eisenach (oder Gotha) `/verbindung` öffnen und
   Bus (12 Euro, ca. 90 Sek., oder Fahrkarte vom Kiosk) bzw. Taxi
   (85 Euro, ca. 45 Sek.) wählen. In Gotha fährt die Thüringerwaldbahn
   zwischen Hauptmarkt und Schloss Friedenstein (4 Euro). Abfahrtsort,
   Geld/Fahrkarte und Cooldown prüft der Server, jede Fahrt steht in
   `rp_transport_trips`.
3. **Leben in Gotha:** 24 Häuser in Altstadt, Schlossviertel,
   Bahnhofsviertel und Weststadt (`/haeuserliste gotha`), alle kaufbar wie
   in Eisenach; `/hauskauf` geht an jedem Wohnhaus in Gotha. Supermarkt,
   Tankstelle, Kiosk, Sparkasse, Kleidung, Immobilien, Autohaus, Werkstatt
   und zwei Garagen sind vor Ort nutzbar.
4. **Arbeit/Behörden:** Jobcenter-Außenstelle Gotha vergibt dieselben
   Jobs; Polizei, Rettung, Feuerwehr, Taxi, Bus und Mechaniker können in
   Gotha `/dienst` beginnen. Notrufe **110/112 aus Gotha** gehen an die
   Polizeiinspektion Gotha (Außenstelle) bzw. das Helios Klinikum Gotha –
   Einsatz und Klingel-Anzeige nennen Stadt und zuständige Stelle.

## Update auf v5

1. Server stoppen, Datenbank sichern.
2. Nur `sql/eisenach_rp_komplett.sql` importieren (4 neue Tabellen, 87 gesamt,
   Gothaer Orte/Häuser/Linien, 2 neue Items mit Bildern).
3. `resources/`, `config/custom.cfg`, README, Checkliste ersetzen;
   Item-Snippet in ox_inventory um die 2 neuen Items ergänzen und die
   SVGs nach `ox_inventory/web/images/` kopieren (optional).
4. Server starten, Konsole: `[datenbank] ... 50 Items, ... 2 Staedte, 6 Linien`.
5. Im Spiel `/gotha`, Busfahrt mit `/verbindung`, `/haeuserliste gotha`
   und einen 110-Testanruf in Gotha prüfen.


## Fraktionen und Jobcenter: So läuft der Beitritt (v6)

**Fraktionen – nur per `/fraktion`** (Bewerbung/Einladung, nicht im Jobcenter):
Polizei Eisenach, Rettungsdienst St. Georg Klinikum, Feuerwehr Eisenach,
Amtsgericht Eisenach (Richter), Immobilien Eisenach (Makler, gibt
Haus-Kaufanfragen frei), Eisenach Presse.

1. `/fraktion` öffnet die Übersicht mit Gehalt, Beschreibung und
   Mitgliederzahl. Fraktion antippen, Bewerbungstext schreiben
   (Mindestlänge in `rp_settings`: `fraktion_bewerbung_min_zeichen`).
2. Die Leitung (Boss-Rang) sieht offene Bewerbungen im selben Menü und
   nimmt an oder lehnt ab. Bei Annahme startet der Spieler im niedrigsten
   Rang – auch wenn er gerade offline ist.
3. Die Leitung kann Spieler direkt einladen (Menü oder
   `/fraktion einladen SPIELER-ID`); der Spieler nimmt die Einladung in
   `/fraktion` an oder lehnt sie ab. Gültigkeit:
   `fraktion_einladung_stunden` (Standard 72).
4. Admins können weiterhin direkt setzen: `/setjobadmin ID JOB RANG`.
5. Bewerbungen, Einladungen und der komplette Verlauf stehen in
   `rp_faction_applications`, `rp_faction_invites`, `rp_faction_history`.
   Text-Befehle gehen auch: `/fraktion bewerben police TEXT`,
   `/fraktion bewerbungen`, `/fraktion annehmen|ablehnen NUMMER`,
   `/fraktion einladung annehmen|ablehnen NUMMER`.

**Jobcenter – direkt annehmen** (`/jobcenter` in Eisenach und Gotha):
Opel-Werk Eisenach, Werkstatt Eisenach, Müllabfuhr Eisenach, Taxi Eisenach,
Stadtverkehr Eisenach, Paketdienst Eisenach, Lieferfahrer Eisenach,
Tankstelle & Shop Eisenach. Das Menü zeigt Beschreibung, Gehalt und Aufgabe.
Fraktionsmitglieder müssen erst mit `/kuendigen` austreten.

Welcher Job welchen Weg nutzt, steht in `rp_jobs.join_type`
(`fraktion` / `jobcenter` / `none`) – per SQL änderbar, danach `/dbreload`.

## Update auf v6

1. Server stoppen, Datenbank sichern.
2. `sql/eisenach_rp_komplett.sql`, `sql/eisenach_rp_komplett.sql` und
   `sql/eisenach_rp_komplett.sql` importieren (102 Tabellen gesamt, `join_type` an `rp_jobs`, Tasten,
   Handy-Modelle, SIM-Anbieter/Tarife, Hilfe-Texte, Einstellungen).
3. `resources/`, `config/custom.cfg`, README, Checkliste und
   `MANIFEST.md` ersetzen; Snippets sind unsere eigenen Datenlisten aus SQL
   (Job-Snippet ggf. in qbx_core aktualisieren).
4. Server starten und `/jobcenter` (nur Direkt-Jobs) sowie `/fraktion`
   (Bewerbung senden, als Leitung annehmen, Einladung testen) prüfen.
5. Design/Handy prüfen: kleines HUD oben rechts, Handy mit Taste I öffnen
   (Modell/SIM/Guthaben/Akku sichtbar, ESC schließt), Charakter F5,
   Inventar F2, im Handyladen Modell + SIM kaufen, Klingelton testen.

## Bezahlen, Schulden & Schufa (v6, alles Ingame/SQL)

Bezahlmethoden (`rp_payment_methods`): **Bargeld, EC-Karte/Girocard,
Kreditkarte Visa, Kreditkarte Mastercard, PayPal, Klarna Rechnung,
Klarna Ratenkauf, SEPA-Überweisung, Handy-Bezahlen (NFC), Gutschein** –
mit Gebühren, Limits und PIN-Regeln in SQL. Im Shop wird die Methode
ausgewählt; EC/NFC über 50 € verlangt die PIN.

- **EC-Karte**: bei der Sparkasse `/eckarte beantragen PIN` (4 Ziffern,
  gehasht gespeichert), 10 € Gebühr, Kontaktlos 50 €, Tageslimit 1.000 €,
  `/eckarte sperren|entsperren|ersatz PIN`, 3× falsche PIN = gesperrt,
  Karte als Item mit Bild im Inventar.
- **PayPal (Ingame)**: `/paypal eroeffnen NAME`, `/paypal aufladen BETRAG`
  vom Girokonto. **Klarna (Ingame)**: `/klarna eroeffnen`, Rahmen nach
  Schufa (1.000–5.000 €), Rechnung 30 Tage oder Ratenkauf 12 Monate mit
  11,9 % Zinsen. **Kreditkarten**: `/kreditkarte visa|mastercard` bei der
  Sparkasse, Limit nach Bonität, Monatsabrechnung als Schuld.
- **Schufa**: Score 0–1000 (Start 750), Stufen sehr gut bis sehr schlecht,
  Verlauf/Einträge in SQL, Anzeige in `/bankmenu`, `/schufa`, `/charakter`.
  Mindest-Scores: Klarna 600, Kredit 650, Handyvertrag 550 (darunter nur
  Prepaid), Hausfinanzierung 700. Guter Score = höherer Rahmen/niedrigere
  Zinsen, pünktliche Raten +3 Punkte, Mahnung −25, Inkasso −60, Pfändung −40.
- **Schulden**: `/kredit BETRAG MONATE` mit Warnung + Gesamtkosten,
  Bestätigung mit `ja`; `/schulden` Liste, `/schulden zahlen ID` Rate
  zahlen, `/kontoauszug` Buchungen. Monatliche Abbuchung, Mahnstufen 1–3
  (5/15/35 €), Inkasso und Pfändung bis zur Pfändungsgrenze 1.500 €.
- **Tipps**: EC-Karte früh holen; Klarna/Kredit nur mit sicherer Rate;
  Score und Schulden regelmäßig prüfen; Prepaid statt Vertrag bei
  schlechtem Score, bis er sich erholt.


## Aktivitäten, Crime & NPC-Zeugen (v7, alles SQL)

Neue Resource `aktivitaeten`, Katalog in `rp_activities`
(37 Aktivitäten: 18 Crime, 19 neutral), Orte in `rp_locations`, 40 neue
Items mit eigenen SVG-Bildern in `rp_items` (gesamt 104 Items), Balance
(Cooldowns, Mindest-Polizei, Beute, Strafen, Zeugen-Chancen) in SQL.
Start am Ort mit **[E]**, Übersicht/Wegpunkte mit `/aktivitaeten`
(`crime`/`neutral`), direkt mit `/aktivitaet KEY`. Team: Leiter erstellt,
andere `/aktivitaet beitreten ID`, Leiter `/aktivitaet los`,
`/aktivitaet status|abbrechen`. Serverseitig geprüft: Ort, Teamgröße,
Mindest-Polizei im Dienst, globale/Spieler-Cooldowns, benötigte Items,
einmalige Belohnung pro Teilnehmer, Logs in `rp_activity_log`/`rp_logs`.

**Crime:** Bankraub Sparkasse Eisenach und Gotha (Team, Geiseln optional
`/geisel nehmen ID|frei`, Tresor-Hack-Minispiel, markiertes Geld,
Alarm an Leitstelle 110, Flucht, Fahndung, Geldwäsche `/geldwaesche`),
Juwelenraub Eisenach/Gotha (Vitrinen-Minispiel, Schmuck/Diamanten/Uhren,
Hehler `/hehler ITEM ANZAHL` mit Abschlag), Tankstellen-/Shop-Überfall,
Geldtransporter, Autodiebstahl, Hauseinbruch, Drogenlabor/-verkauf als
Items, Schwarzmarkt (`/schwarzmarkt liste|kaufen ITEM`), illegale Rennen
(Eisenach → Wartburg), Schmuggel Eisenach–Gotha, Bestechung
(`/bestechen ID BETRAG`, Ziel `/bestechung annehmen|ablehnen`) und
Gefängnisausbruch als Event. Crime-System: Fahndungslevel (`/fahndung`),
Spuren/Beweise für Polizei (`/spuren`, `/spuren sammeln` → Beweis + MDT),
Festnahme (`/festnehmen ID GRUND`) mit Haft, Kaution, Gerichtstermin,
Bußgeld/Schulden und Schufa-Auswirkung, Verhandlung `/verhandeln ID TEXT`.

**NPC-Zeugen:** NPCs in der Nähe von Bankraub, Juwelenraub, Überfall,
Einbruch, Autodiebstahl, Schüssen, Schlägerei und Unfall mit Fahrerflucht
rufen nach kurzer Verzögerung die Polizei an (Leitstelle 110) – mit Ort,
Tat, Täterbeschreibung (Kleidung/Fahrzeug/Kennzeichen wenn sichtbar),
Anzahl Täter und Waffen ja/nein. Zeugen-Chance/Verzögerung stehen in
`rp_settings` (`witness_*`), Maskierung verringert die Beschreibung,
nachts gibt es weniger Zeugen, in Gotha geht die Meldung an die
Polizeiinspektion Gotha. Bei Verletzten/Unfällen rufen NPCs auch Rettung
112. Fehlalarme sind selten möglich. Polizei sieht die Quelle
„NPC-Zeuge“ im Dispatch (`/leitstelle`, `/einsatz annehmen ID`) und die
letzten Meldungen mit `/zeugen`; alles steht in `rp_witness_reports`,
Spam verhindert ein Cooldown pro Tat/Ort.

**Neutral/Alltag:** Angeln, Jagen, Bergbau, Holzfällen, Farming,
Schatzsuche, Fotografie, Zeitungsaustragen, Straßenmusik, Fitnessstudio,
Schwimmen, Fahrradverleih (`/fahrradverleih mieten|zurueck`), Flohmarkt
(`/flohmarkt ITEM PREIS`), Auktionen (`/auktion liste|einstellen|bieten`),
Lotterie (`/lotterie kaufen`), Casino light
(`/casino BETRAG rot|schwarz|ZAHL`), Dating-App (`/dating profil|liste|like`),
Haustiere pflegen und Gartenbau (`/garten pflanzen|ernten|status`).

**Update auf v7:** Server stoppen, Datenbank sichern,
`sql/eisenach_rp_komplett.sql` importieren (124 Tabellen gesamt),
`resources/`, `config/custom.cfg`, README, Checkliste und
`MANIFEST.md` ersetzen, Item-Snippet aktualisieren, Server starten und
`/aktivitaeten`, Bankraub mit Mindest-Polizei, NPC-Zeugen-Meldung im
Dispatch und eine neutrale Aktivität (z. B. Angeln) prüfen.

## Update auf v8: Nur fehlende Teile

Daniel: „Nur fehlende einbauen“ – vorhandene Jobs, Häuser, Banking, Handy,
HUD und MDT bleiben unverändert. Neu ist nur die Resource
`stadt` plus Migration `sql/eisenach_rp_komplett.sql`:

1. **ox_target-Interaktionen** (`rp_target_points`, Labels aus SQL) an
   Jobcenter, Rathaus/Fraktionen, Polizei, Klinikum, Handyladen, Autohaus,
   Werkbank, Makler und allen weiteren Orten aus `rp_locations`.
   Fallback ohne ox_target: **[E]** am Ort oder die bisherigen Befehle.
2. **ox_inventory-Stashes** (`rp_stashes`): Haus-Lager (`/lager` am eigenen
   Haus), Firma/Gang-Lager (`/gang lager`), Polizei-Asservatenkammer
   Eisenach/Gotha (`/assevaten`, nur Polizei im Dienst), Medizin-/
   Gerätelager. Item-Snippet aus `rp_items` (107 Items mit Bildern).
3. **pma-voice + Funk** (`rp_radio_channels`): `/funk KANAL`, `/funk aus`,
   `/funkkanaele` – Leitstelle, Polizei, Rettung, Feuerwehr (Eisenach/Gotha),
   Gericht, Opel, Taxi, Bus. Nur Job im Dienst, Funkgerät-Item nötig
   (`funk_requires_item` in `rp_settings`).
4. **illenium-appearance + qbx_multicharacter**: nur Integration/Doku
   (Startreihenfolge in `config/custom.cfg`, `/aussehen` öffnet den Editor,
   wenn installiert). Outfits/Kleidung bleiben aus SQL (`/kleidung`,
   `/outfit`), Charaktere bleiben unsere SQL-Charaktere.
5. **Fahrzeug-Schlüssel + Tuning**: Schlüssel teilen/entziehen
   (`/schluessel geben|entziehen SPIELERID KENNZEICHEN`, Besitzer bleibt),
   Tuning-Katalog mit Preisen in SQL (`rp_tuning_catalog`, Optik/Leistung/
   Sicherheit), Einbau nur Mechaniker im Dienst (`/tuning KENNZEICHEN`),
   bezahlt vom Besitzer-Konto, Service-Log.
6. **Rechnungs-System** (`rp_invoices`): Polizei/Medic/Feuerwehr/Mechaniker/
   Richter im Dienst stellen Rechnungen
   (`/rechnung stellen SPIELERID BETRAG GRUND`), Spieler zahlen
   (`/rechnungen`, `/rechnung zahlen ID`). Nicht gezahlt nach Zahlungsziel
   (`invoice_due_days`) → Inkasso-Schulden + Schufa-Minus; pünktlich zahlen
   verbessert den Score leicht.
7. **Gangs** (selbst gebaut, SQL): `/gang erstellen NAME` (Gebühr in
   `rp_settings`), Ränge mit Rechten (Einladen/Kicken/Lager/Kasse),
   Einladungen, Mitglieder, Gang-Kasse (`/gang kasse …`), Gang-Lager,
   Territorien Eisenach/Gotha (`/gang gebiete`,
   `/gang gebiet beanspruchen`).
8. **KI-NPCs** (selbst gebaut, SQL): lokale Händler/Questgeber/Empfang an
   Rathaus, Bahnhof, Markt Eisenach, Wartburg-Führer, Hauptmarkt und
   Schloss Friedenstein Gotha (`rp_npc_defs`, lokale Peds = Performance).
   Dialoge (`rp_npc_dialogs`, `/npcfrage STICHWORT`), Quests mit Wegpunkt,
   Ziel-Besuch und Belohnung (`/npc`, `/quests`), NPC-Shop kaufen/verkaufen
   (`rp_npc_shop_items`). Optionale KI-API nur serverseitig: in SQL
   `npc_ai_enabled` aktivieren und Key als Convar `eisenach_npc_ai_key` in
   der server.cfg setzen – **nie im Client**, ohne Aktivierung antworten
   die SQL-Dialoge.

**Nicht eingebaut:** keine gekauften/geleakten/kopierten Scripts, kein
lb-phone, kein ps-mdt, kein Renewed-Banking, kein qbx_hud. Framework-
Abhängigkeiten (QBox/ox_*/pma-voice/illenium-appearance/
qbx_multicharacter) installiert Daniel per txAdmin-Rezept; sie gehören
nicht zu unserem Script (100% Selfmade bleibt).

**Update-Schritte:** `sql/eisenach_rp_komplett.sql` importieren, Item-Snippet
um die 3 neuen Items (Rechnung, Gang-Tuch, Quest-Marke) ergänzen und die
3 SVGs nach `ox_inventory/web/images/` kopieren, `config/custom.cfg`
übernehmen (neue Startreihenfolge + `ensure stadt`), Server
neu starten, `/dbreload`.
9. **E57-Sirene nur Feuerwehr + Divera-24/7-Melder:** Bei Feuerwehr-Alarm
   (Brand, technische Hilfe, 112-Feuerwehr-Einsatz über Leitstelle oder
   NPC-Meldung) heult die **E57-Sirene in der ganzen Stadt** – Eisenach
   bzw. Gotha je Einsatzort, Lautstärke nach Entfernung zu den
   Sirenen-Standorten in SQL (`rp_sirens`: Feuerwache, Rathaus, Wartburg /
   Hauptmarkt, Schloss Friedenstein, Bahnhof Gotha). Eigener generierter
   Heulton per WebAudio/NUI, keine fremde Audiodatei; Dauer/Wiederholung/
   Lautstärke in `rp_settings` (`e57_*`), abschaltbar. Probealarm nur
   Feuerwehr-Leitung/Admin: `/probealarm eisenach|gotha`.
   **Divera-Melder:** Feuerwehr **und** Rettungsdienst bekommen
   Melder-Alarm wie Divera 24/7 (Pager-Anzeige mit Stichwort, Ort,
   Priorität, Alarmton je Fraktion, Wegpunkt), Rückmeldung
   `/melder komme|nicht|spaeter`, Bereitschaft `/melder bereit an|aus`,
   Status `/melder status`, Verlauf in SQL (`rp_pager_alerts`,
   `rp_pager_responses`). Nur Mitglieder im Dienst oder mit
   Melder-Bereitschaft. **Rettungsdienst: Melder, aber keine E57-Sirene.
   Polizei: Dispatch/Funk, keine Sirene.**

## Update auf v9: Job-Ketten, Handy-Apps, neue Orte

- **Job-Ketten für alle Jobs wie Opel** (`rp_job_chains`,
  `rp_job_chain_steps`, Fortschritt/Log/Bewertungen in SQL): Mechaniker
  (Diagnose/Ersatzteile/Reparatur/Probefahrt), Taxi (Fahrgast-Bewertung
  1–5 Sterne mit Bonus), Bus (Linienplan mit Haltestellen), Paket
  (Touren), Müll (Routen), Lieferung (Eisenach–Gotha), Shop
  (Kasse/Regale), Polizei (Streife/Kontrolle/Bericht), Rettung
  (Behandlung/Transport/Übergabe), Feuerwehr (Löschen/Technik), dazu
  Presse, Makler und Richter. Ablauf: `/kette` zeigt Schritt + Wegpunkt,
  am Ort `/kette fertig` startet die Arbeitsdauer (Fortschrittsbalken),
  danach erneut `/kette fertig` für Belohnung. 3 Ketten pro Schicht =
  Schichtbonus (in SQL einstellbar). Opel-Kette bleibt wie bisher.
- **Handy-UI vertieft:** `/handyapps` öffnet alle Apps mit aktuellen
  SQL-Daten: Anrufe, SMS, Sparkasse/Bank (Konto/Bargeld),
  Kleinanzeigen, Stadtnachrichten, Jobangebote, Divera-Melder
  (Feuerwehr/Rettung) und Wetter. App-Katalog in `rp_phone_apps`.
- **Neue Orte:** Waltershausen, Bad Salzungen, Ruhla und Wutha-Farnroda
  als Orte in SQL (`rp_cities`, `rp_locations`, Zuständigkeiten
  Polizei/Rettung, Bus-Linien ab Eisenach) mit je 8 kaufbaren Häusern –
  gesamt jetzt 120 Häuser, alle kaufbar. Thematisch auf der GTA-Karte
  platziert, keine echte Karte.

**Update v10:** `sql/eisenach_rp_komplett.sql` importieren, alte `resources/[custom]`-Ordner loeschen, neue Kategorie-Ordner kopieren, Server neu
starten, `/dbreload`.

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
- **Eine Datei:** `sql/eisenach_rp_komplett.sql` enthält alle Stufen 01-13 in
  richtiger Reihenfolge: 154 Tabellen, 15 Jobs, 120 Häuser (alle kaufbar),
  107 Items mit Bildern, 107 Orte, 37 Aktivitäten, Einstellungen und
  Resource-Registry. Installation: MariaDB anlegen, diese eine SQL
  importieren, txAdmin QBox, `config/custom.cfg` anpassen.
- Erneuter Import ist soweit möglich idempotent (CREATE TABLE IF NOT EXISTS,
  INSERT ... ON DUPLICATE KEY UPDATE / INSERT IGNORE, ADD COLUMN/INDEX
  IF NOT EXISTS). Alte Einzel-SQLs werden gelöscht; es gilt nur die eine Komplett-SQL.


## v12: Cleanup, TODO, Mapping, Blender, Animationen, Menüs

- GitHub aufgeräumt: alte `[custom]`-Resources, alte Einzel-SQLs und Archive gelöscht; Regel: bei jeder Runde Unnötiges löschen.
- `TODO.md`: nur offene Punkte, Erledigtes wird gelöscht.
- Mapping `resources/[maps]/eisenach_maps`: Props/Blips/Marker/Teleport-Innenräume per SQL, Weihnachtsmarkt-Deko, eigene Blender-Modelle (Schilder, Bude) als .obj/.mtl auf GitHub, .blend/.fbx/Vorschau lokal in der ZIP; .ydr/.ytyp/.ymap per Sollumz/CodeWalker + Live-Test.
- Animationen `resources/[spieler]/animationen`: `/emote` Menü aus SQL mit Props je Fraktion/Job; echte .ycd-Clips per Sollumz/CodeWalker + Live-Test.
- Menüs `resources/[spieler]/menues`: Hauptmenü, Job, Fraktion, Handy, Bank, Haus, Fahrzeug, Admin, Emotes, Inventar; dunkles Blau-Schwarz mit Orange, eigenständig, Punkte/Farben in SQL, F1 oder `/menu`.
- Mega-Server-Ideen nur als Beispiele in MANIFEST/TODO, nichts kopiert.

## v13: Mining-Job (Spielgeld), Einreise, Handy-Notizblock

- **Mining-Job fiktiv:** Wartburg-Coin ist eine erfundene Spielwährung, **kein echtes Bitcoin/Krypto, kein Mining auf Spieler-PCs, keine echte Auszahlung**. Anlagen klein/mittel/groß kaufen (`/mining`), starten/stoppen, Stromkosten und Verschleiß in SQL, Wartung, Übertaktung mit mehr Ertrag/Strom/Verschleiß, Dienst-Bonus als Mining-Job, Coins nur gegen Spielgeld aufs Konto verkaufen mit Tageslimit. Job im Jobcenter, Ränge Mining-Helfer bis Mining-Leiter, Menü dunkel/orange, 3 neue Items mit Bildern.
- **Einreise/Whitelist-Menü:** `/einreise` mit Regeln und Bewerbung in SQL, Team entscheidet mit `/einreise liste|annehmen|ablehnen ID` (Admin), Annahme trägt die Lizenz in die Whitelist ein.
- **Handy-Notizblock:** `/notizblock`, `/notizblock neu TEXT`, `/notizblock loeschen ID`, Notizen nur für den eigenen Charakter in SQL, als Handy-App und Menüpunkt eingetragen.
- Alles in der einen SQL `sql/eisenach_rp_komplett.sql`, eigene Ordner `resources/[jobs]/mining` und `resources/[core]/einreise`, in `config/custom.cfg` und SQL-Registry eingetragen.

## v14: Polizei Plus

Eigene Resource `resources/[fraktionen]/polizei_plus`, alles SQL, Menüs dunkel/orange:
- `/polizei` Übersicht, `/leitstelle110` Prioritäten/Eskalation/nächste freie Einheit
- `/kontrolle ID GRUND` mit Haftbefehl-/Bußgeld-/Lizenz-Abgleich, `/akte NAME` MDT-Akte
- `/festnahme ID GRUND` mit Handschellen + Gerichts-Fall, `/durchsuchen ID`, `/entfesseln ID`
- `/asservat` Beweiskette versiegeln/übergeben/Verlauf, `/kamera` Stadt-Kameras Eisenach/Gotha
- `/verfolgung start|stop` mit Funk + Blip-Updates, `/streife` Checkpoints mit Bonus, `/panik` Panikknopf
- 3 neue Items mit Bildern: Handschellen, Bodycam, Asservatenbeutel
