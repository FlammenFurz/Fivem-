-- Eisenach RP v3: ALLES per Datenbank.
-- Zentrale Items mit Bildern + Einstellungen, Orte, Texte, Kataloge.
-- Neuinstallation: nach 01/02/03 importieren. Update von v2: nur diese Datei.
-- Wiederholbar (IF NOT EXISTS / ON DUPLICATE KEY UPDATE).
SET NAMES utf8mb4;
SET time_zone = '+01:00';

CREATE TABLE IF NOT EXISTS `rp_items` (
    `item_key` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `description` VARCHAR(255) NOT NULL DEFAULT '',
    `category` VARCHAR(64) NOT NULL DEFAULT 'Sonstiges',
    `weight` INT UNSIGNED NOT NULL DEFAULT 100 COMMENT 'Gramm',
    `price` DECIMAL(12,2) NOT NULL DEFAULT 0.00 COMMENT 'empfohlener Kaufpreis',
    `sell_price` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    `stackable` TINYINT(1) NOT NULL DEFAULT 1,
    `usable` TINYINT(1) NOT NULL DEFAULT 0,
    `need_type` VARCHAR(16) NULL COMMENT 'hunger/thirst',
    `need_amount` INT UNSIGNED NOT NULL DEFAULT 0,
    `image` VARCHAR(255) NOT NULL COMMENT 'Bildpfad in eisenach_items',
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`item_key`), KEY `idx_items_category` (`category`,`active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_settings` (
    `setting_key` VARCHAR(96) NOT NULL, `value` VARCHAR(255) NOT NULL,
    `value_type` VARCHAR(16) NOT NULL DEFAULT 'text', `description` VARCHAR(255) NOT NULL DEFAULT '',
    PRIMARY KEY (`setting_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_locations` (
    `loc_key` VARCHAR(64) NOT NULL, `category` VARCHAR(32) NOT NULL, `name` VARCHAR(128) NOT NULL,
    `ref_id` VARCHAR(64) NOT NULL DEFAULT '', `x` DOUBLE NOT NULL, `y` DOUBLE NOT NULL, `z` DOUBLE NOT NULL,
    `heading` DOUBLE NOT NULL DEFAULT 0, `sprite` INT NOT NULL DEFAULT 0, `color` INT NOT NULL DEFAULT 0,
    `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`loc_key`), KEY `idx_locations_cat` (`category`,`active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_texts` (
    `text_key` VARCHAR(64) NOT NULL, `title` VARCHAR(128) NOT NULL, `body` TEXT NOT NULL,
    PRIMARY KEY (`text_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_announcements` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `body` VARCHAR(255) NOT NULL,
    `sort_order` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`id`), KEY `idx_ann_active` (`active`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_job_tasks` (
    `job` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `reward` DECIMAL(10,2) NOT NULL,
    `skill` VARCHAR(64) NOT NULL DEFAULT '', `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`job`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_outfits_catalog` (
    `name` VARCHAR(64) NOT NULL, `price` DECIMAL(10,2) NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_restaurant_menu` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `name` VARCHAR(128) NOT NULL,
    `price` DECIMAL(10,2) NOT NULL, `sort_order` INT NOT NULL DEFAULT 0,
    `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_leases_catalog` (
    `lease_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL,
    `rent` DECIMAL(12,2) NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`lease_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_agencies` (
    `number` VARCHAR(16) NOT NULL, `agency` VARCHAR(32) NOT NULL, `label` VARCHAR(128) NOT NULL,
    `jobs` VARCHAR(255) NOT NULL DEFAULT '' COMMENT 'Komma-Liste der Job-Keys',
    PRIMARY KEY (`number`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_admin_role_limits` (
    `role` VARCHAR(32) NOT NULL, `money_limit` DECIMAL(14,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (`role`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_skills_catalog` (
    `skill_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL,
    `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`skill_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_company_types` (
    `type_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL,
    `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`type_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_fines_catalog` (
    `offense_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL,
    `min_amount` DECIMAL(10,2) NOT NULL, `max_amount` DECIMAL(10,2) NOT NULL,
    `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`offense_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `rp_items` (`item_key`,`label`,`description`,`category`,`weight`,`price`,`sell_price`,`stackable`,`usable`,`need_type`,`need_amount`,`image`,`active`) VALUES
('wasser','Wasserflasche','Eine Flasche Wasser (0,5 l).','Getränke',500,1.20,0.50,1,1,'thirst',50,'images/wasser.svg',1),
('broetchen','Belegtes Brötchen','Frisch belegt aus Eisenach.','Essen',300,0.80,0.30,1,1,'hunger',35,'images/broetchen.svg',1),
('kaffee','Kaffee to go','Heißer Kaffee zum Mitnehmen.','Getränke',300,2.50,1.00,1,1,'thirst',30,'images/kaffee.svg',1),
('energydrink','Energydrink','Gibt dir einen Schub.','Getränke',350,2.20,0.90,1,1,'thirst',35,'images/energydrink.svg',1),
('schokoriegel','Schokoriegel','Süßer Snack für unterwegs.','Essen',100,1.30,0.50,1,1,'hunger',20,'images/schokoriegel.svg',1),
('brot','Brot','Frisches Brot vom Bäcker.','Essen',400,2.20,0.90,1,1,'hunger',45,'images/brot.svg',1),
('apfel','Apfel','Frischer Apfel.','Essen',150,0.60,0.25,1,1,'hunger',20,'images/apfel.svg',1),
('fertiggericht','Fertiggericht','Schnelle Mahlzeit zum Aufwärmen.','Essen',500,4.50,1.80,1,1,'hunger',60,'images/fertiggericht.svg',1),
('bratwurst','Thüringer Bratwurst','Frisch vom Grill.','Essen',300,5.00,2.00,1,1,'hunger',50,'images/bratwurst.svg',1),
('bratwurst_weihnacht','Bratwurst Weihnachtsmarkt','Frisch vom Grill am Weihnachtsmarkt.','Weihnachtsmarkt',300,5.00,2.00,1,1,'hunger',50,'images/bratwurst_weihnacht.svg',1),
('bratwurst_teller','Bratwurst-Teller','Bratwurst mit Brötchen auf dem Teller.','Essen',600,7.50,3.00,1,1,'hunger',70,'images/bratwurst_teller.svg',1),
('wurst','Wurst (roh)','Rohe Wurst zum Weiterverarbeiten.','Material',300,2.50,1.00,1,0,NULL,0,'images/wurst.svg',1),
('fisch','Fisch','Frisch gefangen an der Hörsel.','Essen',800,6.00,3.50,1,1,'hunger',40,'images/fisch.svg',1),
('gluehwein','Glühwein','Heißer Glühwein vom Weihnachtsmarkt Eisenach.','Weihnachtsmarkt',400,4.00,1.50,1,1,'thirst',30,'images/gluehwein.svg',1),
('kinderpunsch','Kinderpunsch','Heißer Kinderpunsch, ohne Alkohol.','Weihnachtsmarkt',400,3.00,1.20,1,1,'thirst',35,'images/kinderpunsch.svg',1),
('lebkuchen','Lebkuchenherz','Lebkuchenherz mit Zuckerschrift.','Weihnachtsmarkt',200,3.50,1.40,1,1,'hunger',25,'images/lebkuchen.svg',1),
('gebrannte_mandeln','Gebrannte Mandeln','Süße Mandeln vom Weihnachtsmarkt.','Weihnachtsmarkt',200,3.50,1.40,1,1,'hunger',25,'images/gebrannte_mandeln.svg',1),
('verbandskasten','Verbandskasten','Erste Hilfe für unterwegs.','Medizin',1500,35.00,15.00,0,1,NULL,0,'images/verbandskasten.svg',1),
('verband','Verband','Verbandmaterial für kleine Wunden.','Medizin',100,7.00,3.00,1,1,NULL,0,'images/verband.svg',1),
('alkohol','Desinfektionsmittel','Zum Desinfizieren von Wunden.','Medizin',300,6.00,2.50,1,0,NULL,0,'images/alkohol.svg',1),
('schmerzmittel','Schmerzmittel','Tabletten gegen Schmerzen.','Medizin',50,9.00,4.00,1,1,NULL,0,'images/schmerzmittel.svg',1),
('medikament','Medikament','Verschreibungspflichtiges Medikament.','Medizin',100,25.00,10.00,1,1,NULL,0,'images/medikament.svg',1),
('reparaturset','Reparaturset','Werkzeug für kleine Fahrzeugreparaturen.','Werkzeug',3000,120.00,50.00,0,1,NULL,0,'images/reparaturset.svg',1),
('reparaturkit','Reparatur-Kit','Selbst gebautes Reparatur-Kit.','Werkzeug',1500,60.00,25.00,1,1,NULL,0,'images/reparaturkit.svg',1),
('werkzeug','Werkzeug','Einzelnes Werkzeug für Handwerker.','Werkzeug',800,35.00,18.00,1,0,NULL,0,'images/werkzeug.svg',1),
('benzin_kanister','Benzinkanister','10 Liter Kraftstoff.','Fahrzeug',8000,25.00,10.00,0,1,NULL,0,'images/benzin_kanister.svg',1),
('holz','Holz','Holz zum Bauen und Basteln.','Material',1000,8.00,4.00,1,0,NULL,0,'images/holz.svg',1),
('metall','Metall','Metall zum Bauen und Basteln.','Material',1000,12.00,6.00,1,0,NULL,0,'images/metall.svg',1),
('moebel_stuhl','Holzstuhl','Stuhl für dein Zuhause.','Möbel',3000,180.00,70.00,1,0,NULL,0,'images/moebel_stuhl.svg',1),
('moebel_tisch','Holztisch','Tisch für dein Zuhause.','Möbel',5000,650.00,260.00,1,0,NULL,0,'images/moebel_tisch.svg',1),
('moebel_sofa','Sofa','Bequemes Sofa für dein Zuhause.','Möbel',20000,1450.00,580.00,0,0,NULL,0,'images/moebel_sofa.svg',1),
('moebel_fernseher','Fernseher','Fernseher für dein Zuhause.','Möbel',8000,990.00,400.00,0,0,NULL,0,'images/moebel_fernseher.svg',1),
('moebel_bett','Bett','Bett für dein Zuhause.','Möbel',25000,1200.00,480.00,0,0,NULL,0,'images/moebel_bett.svg',1),
('moebel_pflanze','Zimmerpflanze','Pflanze für dein Zuhause.','Möbel',2000,120.00,48.00,1,0,NULL,0,'images/moebel_pflanze.svg',1),
('moebel_regal','Regal','Regal für dein Zuhause.','Möbel',12000,520.00,210.00,0,0,NULL,0,'images/moebel_regal.svg',1),
('moebel_lampe','Stehlampe','Lampe für dein Zuhause.','Möbel',4000,240.00,96.00,1,0,NULL,0,'images/moebel_lampe.svg',1),
('handy','Handy','Smartphone mit Eisenach-RP-Nummer.','Alltag',200,299.00,120.00,0,1,NULL,0,'images/handy.svg',1),
('ausweis','Personalausweis','Dein Personalausweis.','Dokumente',20,0.00,0.00,0,1,NULL,0,'images/ausweis.svg',1),
('fuehrerschein','Führerschein','Führerschein Klasse B.','Dokumente',20,600.00,0.00,0,1,NULL,0,'images/fuehrerschein.svg',1),
('angelschein','Angelschein','Erlaubnis zum Angeln an der Hörsel.','Dokumente',20,50.00,0.00,0,1,NULL,0,'images/angelschein.svg',1),
('fahrzeugschluessel','Fahrzeugschlüssel','Schlüssel zu deinem Fahrzeug.','Alltag',50,0.00,0.00,1,1,NULL,0,'images/fahrzeugschluessel.svg',1),
('hausschluessel','Hausschlüssel','Schlüssel zu deinem Haus.','Alltag',50,0.00,0.00,1,1,NULL,0,'images/hausschluessel.svg',1),
('tierfutter','Tierfutter','Futter für Hund oder Katze.','Alltag',1000,8.00,3.00,1,1,NULL,0,'images/tierfutter.svg',1),
('taschenlampe','Taschenlampe','Licht für dunkle Ecken.','Alltag',300,15.00,6.00,0,1,NULL,0,'images/taschenlampe.svg',1),
('funkgeraet','Funkgerät','Funkgerät für Job und Leitstelle.','Alltag',400,180.00,80.00,0,1,NULL,0,'images/funkgeraet.svg',1),
('handschellen','Handschellen','Diensthandschellen der Polizei.','Behörden',300,45.00,0.00,0,1,NULL,0,'images/handschellen.svg',1),
('rucksack','Rucksack','Mehr Platz für deine Sachen.','Alltag',1000,60.00,25.00,0,1,NULL,0,'images/rucksack.svg',1),
('andenken_wartburg','Wartburg-Andenken','Erinnerung an die Wartburg-Führung in Eisenach.','Sonstiges',200,12.00,5.00,1,0,NULL,0,'images/andenken_wartburg.svg',1)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`description`=VALUES(`description`),`category`=VALUES(`category`),
`weight`=VALUES(`weight`),`price`=VALUES(`price`),`sell_price`=VALUES(`sell_price`),`stackable`=VALUES(`stackable`),
`usable`=VALUES(`usable`),`need_type`=VALUES(`need_type`),`need_amount`=VALUES(`need_amount`),`image`=VALUES(`image`),`active`=1;

INSERT INTO `rp_settings` (`setting_key`,`value`,`value_type`,`description`) VALUES
('server_name','Eisenach RP','text','Servername'),
('start_balance','1000','number','Startguthaben Konto'),
('start_cash','500','number','Start-Bargeld'),
('needs_tick_minutes','5','number','Bedürfnisse-Tick Minuten'),
('hunger_loss','2','number','Hunger-Verlust pro Tick'),
('thirst_loss','3','number','Durst-Verlust pro Tick'),
('announce_minutes','15','number','Ankündigungs-Intervall Minuten'),
('whitelist_enabled','0','bool','Whitelist an/aus'),
('admin_max_money','100000','number','Admin Geld-Obergrenze'),
('admin_cooldown_sec','1','number','Admin-Befehl Cooldown'),
('ring_seconds','25','number','Handy Klingeldauer Sekunden'),
('housing_down_percent','20','number','Haus Anzahlung Prozent'),
('housing_installments','24','number','Haus Raten Anzahl'),
('housing_interest_percent','4.0','number','Haus Zinsen Prozent'),
('housing_resell_bank_percent','70','number','Haus Rückkauf Prozent'),
('housing_enter_distance','15','number','Haus Betreten Distanz'),
('housing_storage_per_room','50','number','Hauslager pro Zimmer'),
('housing_max_furniture_per_room','12','number','Möbel pro Zimmer'),
('housing_alarm_price','2500','number','Alarmanlage Preis'),
('housing_base_price','180000','number','Hauskauf Basispreis'),
('housing_price_per_room','45000','number','Hauskauf Preis pro Zimmer'),
('housing_monthly_cost_factor','0.0012','number','Haus Nebenkosten Faktor'),
('furniture_refund_percent','40','number','Möbel Rückgabe Prozent'),
('salary_tick_minutes','15','number','Gehalt-Tick Minuten'),
('task_cooldown_sec','120','number','Job-Aufgaben Cooldown'),
('fine_min','10','number','Bußgeld Minimum'),
('fine_max','2500','number','Bußgeld Maximum'),
('transfer_max','100000','number','Überweisung Maximum'),
('tip_max','500','number','Trinkgeld Maximum'),
('job_offer_reward_max','50000','number','Auftrag Belohnung Maximum'),
('company_price_max','100000','number','Firmenpreis Maximum'),
('fuel_price_per_liter','1.79','number','Tankpreis pro Liter'),
('impound_fee','250','number','Abschlepphof Gebühr'),
('repair_price','150','number','Werkstatt Reparaturpreis'),
('company_fee','2500','number','Firmengründung Gebühr'),
('supply_delivery_minutes','10','number','Lieferzeit Minuten'),
('supply_max_amount','500','number','Großhandel Max Menge'),
('company_npc_sale_percent','80','number','Firmen NPC-Verkauf Prozent'),
('company_sale_cooldown_sec','60','number','Firmenverkauf Cooldown'),
('christmas_market_enabled','1','bool','Weihnachtsmarkt an/aus'),
('christmas_open_hour','10','number','Weihnachtsmarkt Öffnung'),
('christmas_close_hour','22','number','Weihnachtsmarkt Schließung'),
('pet_dog_price','450','number','Hund Preis'),
('pet_cat_price','250','number','Katze Preis'),
('driving_theory_price','150','number','Fahrschule Theorie'),
('driving_practice_price','450','number','Fahrschule Praxis'),
('tuev_price','90','number','TÜV Preis')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),`value_type`=VALUES(`value_type`),`description`=VALUES(`description`);

INSERT INTO `rp_locations` (`loc_key`,`category`,`name`,`ref_id`,`x`,`y`,`z`,`heading`,`sprite`,`color`) VALUES
('spawn','spawn','Bahnhof Eisenach (Spawn)','',-1037,-2738,20,330,357,5),
('rathaus','place','Rathaus Eisenach','',-552,-190,38.2,0,419,2),
('polizei','place','Polizei Eisenach','',441,-981,30.7,0,60,3),
('klinikum','place','St. Georg Klinikum','',295,-1446,29.9,0,61,1),
('bahnhof','place','Bahnhof Eisenach','',-1037,-2738,20,0,357,5),
('arbeitsagentur','place','Arbeitsagentur Eisenach','',-262,-964,31.2,0,351,2),
('fahrschule','place','Fahrschule Eisenach','',-709,-1331,5,0,315,5),
('wartburg','place','Wartburg','',-1450,520,90,0,486,46),
('opel','place','Opel-Werk Eisenach','',1100,-2000,30,0,446,4),
('feuerwehr','place','Feuerwehr Eisenach','',1193,-1464,34.7,0,436,1),
('gericht','place','Amtsgericht Eisenach','',-552,-190,38.2,0,419,6),
('bank_sparkasse','bank','Sparkasse Eisenach','',-120,-1100,29,0,108,2),
('atm_bahnhof','bank','Geldautomat Bahnhof','',-1030,-2730,20,0,108,2),
('atm_markt','bank','Geldautomat Marktplatz','',-520,-220,38,0,108,2),
('shop_kiosk','shop','Kiosk Bahnhof','kiosk',-1045,-2750,20,0,52,2),
('shop_supermarkt','shop','Supermarkt Eisenach','supermarkt',25,-1340,29.5,0,52,2),
('shop_tankstelle','shop','Tankstelle Eisenach','tankstelle',265,-1260,29,0,52,2),
('kleidung_altstadt','clothing','Kleidungsgeschäft Altstadt','',-160,-300,39,0,73,6),
('kleidung_bahnhof','clothing','Modehaus Bahnhofstraße','',-800,-1100,29,0,73,6),
('tuev','tuev','TÜV Eisenach','',-350,-140,39,0,446,5),
('jobcenter','jobcenter','Arbeitsagentur','',-262,-964,31.2,0,351,2),
('autohaus','dealer','Autohaus Eisenach','',-56,-1096,26.4,0,225,2),
('garage_bahnhof','garage','Garage Bahnhof','bahnhof',-1040,-2700,20,0,357,2),
('garage_rathaus','garage','Garage Rathaus','rathaus',-560,-210,38,0,357,2),
('garage_klinikum','garage','Garage Klinikum','klinikum',310,-1430,29,0,357,2),
('garage_opel','garage','Garage Opel-Werk','opel',1080,-1980,30,0,357,2),
('abschlepphof','impound','Abschlepphof Eisenach','',409,-1623,29,0,68,1),
('makler','makler','Immobilien Eisenach','',-716,261,83.1,0,374,2),
('haus_innenraum','interior','Haus-Innenraum','',-774,342,196,180,0,0),
('gefaengnis','jail','Gefängnis','',1641,2571,45,0,0,0),
('restaurant','restaurant','Restaurant Eisenach','',-560,-260,38,0,93,2),
('weihnachtsmarkt','christmas','Weihnachtsmarkt Eisenach','',-540,-230,38,0,486,1),
('tierheim','petshop','Tierheim Eisenach','',-700,-1000,29,0,141,6),
('werkbank','workbench','Werkbank','',-347,-133,39,0,446,5)
ON DUPLICATE KEY UPDATE `category`=VALUES(`category`),`name`=VALUES(`name`),`ref_id`=VALUES(`ref_id`),`x`=VALUES(`x`),`y`=VALUES(`y`),`z`=VALUES(`z`),`heading`=VALUES(`heading`),`sprite`=VALUES(`sprite`),`color`=VALUES(`color`),`active`=1;

INSERT INTO `rp_texts` (`text_key`,`title`,`body`) VALUES
('regeln','Regeln Eisenach RP','1. Realistisches Roleplay, kein RDM/VDM.\n2. Kein Fail-RP, keine Beleidigungen.\n3. Notruf-Missbrauch wird bestraft.\n4. Admin-Anweisungen folgen.\n5. Viel Spaß in Eisenach!'),
('hilfe_geld','Geld & Bank','/konto /einzahlen /abheben /ueberweisen'),
('hilfe_handy','Handy','/handy /apps /sms /anrufen'),
('hilfe_jobs','Jobs','/dienst /jobhilfe /skills /zweitjob'),
('hilfe_fahrzeuge','Fahrzeuge & Häuser','/autohaus /garage /haeuserliste /haus'),
('hilfe_notruf','Notruf','/110 Polizei, /112 Rettung/Feuerwehr'),
('hilfe_items','Items','/items zeigt alle Items mit Bildern aus der Datenbank'),
('hilfe_support','Support','/report für Hilfe vom Team')
ON DUPLICATE KEY UPDATE `title`=VALUES(`title`),`body`=VALUES(`body`);

DELETE FROM `rp_announcements`;
INSERT INTO `rp_announcements` (`body`,`sort_order`) VALUES
('Willkommen in Eisenach RP! Mit /hilfe findest du alle Befehle.',1),
('Notruf: Polizei 110, Rettung/Feuerwehr 112 - im Handy oder per /110 und /112.',2),
('Alle Häuser sind kaufbar: /haeuserliste oder /hauskauf direkt am Haus.',3),
('Arbeit gesucht? Arbeitsagentur am Bahnhof oder /jobhilfe.',4),
('Alle Items mit Bildern: /items',5);

INSERT INTO `rp_job_tasks` (`job`,`label`,`reward`,`skill`) VALUES
('opel','Karosserie montieren',45,'handwerk'),
('taxi','Fahrgast befördern',35,'fahren'),
('bus','Linie fahren',40,'fahren'),
('muell','Tonnen leeren',38,'sport'),
('paket','Pakete zustellen',36,'fahren'),
('mechanic','Fahrzeug reparieren',50,'handwerk'),
('lieferant','Ware ausliefern',42,'fahren'),
('shop','Kunden bedienen',30,'verkauf'),
('police','Streife fahren',40,'fahren'),
('ambulance','Patient versorgen',45,'medizin'),
('feuerwehr','Einsatzbereitschaft',40,'sport')
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`reward`=VALUES(`reward`),`skill`=VALUES(`skill`),`active`=1;

INSERT INTO `rp_outfits_catalog` (`name`,`price`) VALUES ('Alltag',80),('Arbeit',120),('Sport',95),('Anzug',350),('Winter',160)
ON DUPLICATE KEY UPDATE `price`=VALUES(`price`),`active`=1;
DELETE FROM `rp_restaurant_menu`;
INSERT INTO `rp_restaurant_menu` (`name`,`price`,`sort_order`) VALUES ('Thüringer Bratwurst',9.50,1),('Klöße mit Roulade',16.90,2),('Kartoffelsuppe',7.50,3),('Kaffee und Kuchen',6.50,4);
INSERT INTO `rp_leases_catalog` (`lease_key`,`label`,`rent`) VALUES ('tankstelle','Tankstelle Eisenach',3000),('werkstatt','Werkstatt Eisenach',2500),('kiosk','Kiosk Bahnhof',1200),('supermarkt','Supermarkt Eisenach',4000)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`rent`=VALUES(`rent`),`active`=1;
INSERT INTO `rp_agencies` (`number`,`agency`,`label`,`jobs`) VALUES ('110','police','Polizei Eisenach','police'),('112','rettung','Rettungsdienst/Feuerwehr Eisenach','ambulance,feuerwehr')
ON DUPLICATE KEY UPDATE `agency`=VALUES(`agency`),`label`=VALUES(`label`),`jobs`=VALUES(`jobs`);
INSERT INTO `rp_admin_role_limits` (`role`,`money_limit`) VALUES ('support',0),('mod',0),('admin',100000),('owner',250000)
ON DUPLICATE KEY UPDATE `money_limit`=VALUES(`money_limit`);
INSERT INTO `rp_skills_catalog` (`skill_key`,`label`) VALUES ('fahren','Fahren'),('handwerk','Handwerk'),('medizin','Medizin'),('verkauf','Verkauf'),('sport','Sport')
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`active`=1;
INSERT INTO `rp_company_types` (`type_key`,`label`) VALUES ('handwerk','Handwerk'),('transport','Transport'),('gastronomie','Gastronomie'),('reinigung','Reinigung')
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`active`=1;
INSERT INTO `rp_fines_catalog` (`offense_key`,`label`,`min_amount`,`max_amount`) VALUES
('falschparken','Falschparken',20,80),('geschwindigkeit','Geschwindigkeitsverstoß',30,500),
('rotlicht','Rotlichtverstoß',90,360),('handy_am_steuer','Handy am Steuer',100,200),
('koerperverletzung','Körperverletzung',250,2500),('diebstahl','Diebstahl',100,1500)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`min_amount`=VALUES(`min_amount`),`max_amount`=VALUES(`max_amount`),`active`=1;
-- Crafting-Tippfehler korrigieren (brotchen -> broetchen, zentrales Item)
UPDATE `rp_crafting_recipes` SET `ingredients`='wurst:1,broetchen:1' WHERE `result_item`='bratwurst_teller';
-- Shop-/Großhandels-Namen an zentrale Items angleichen
UPDATE `rp_shop_items` s JOIN `rp_items` i ON i.item_key=s.item SET s.label=i.label;
UPDATE `rp_supply_catalog` s JOIN `rp_items` i ON i.item_key=s.item SET s.label=i.label;
INSERT INTO `rp_migrations` (`version`) VALUES ('04_items_datenbank')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);
