-- Eisenach RP v6 Design: Handy/Charakter/Inventar nur auf Aufruf.
-- Dauerhaft sichtbar ist nur das kleine moderne HUD oben rechts.
-- Tastenbelegung steht in rp_settings und kann von Daniel geaendert werden
-- (danach /dbreload bzw. Neustart; FiveM merkt sich eigene Belegungen je Spieler).
-- Neuinstallation: nach 01-07 importieren. Update: nur diese Datei.
SET NAMES utf8mb4;
SET time_zone = '+01:00';

INSERT INTO `rp_settings` (`setting_key`,`value`,`value_type`,`description`) VALUES
('key_handy','I','text','Taste: Handy oeffnen/schliessen (nur auf Aufruf, ESC schliesst)'),
('key_charakter','F5','text','Taste: Charakter-Menue oeffnen (nur auf Aufruf)'),
('key_inventar','F2','text','Taste: Inventar oeffnen (nur auf Aufruf)'),
('key_hud','F9','text','Taste: kleines HUD oben rechts ein/aus'),
('key_items','F6','text','Taste: Item-Katalog mit Bildern oeffnen (nur auf Aufruf)')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),`value_type`=VALUES(`value_type`),`description`=VALUES(`description`);

INSERT INTO `rp_texts` (`text_key`,`title`,`body`) VALUES
('hilfe_handy','Handy','Handy mit Taste I oeffnen/schliessen (ESC schliesst), oder /handy. Anrufen, SMS, Posteingang, Apps und Notruf 110/112 im Handy. Das Handy ist nur sichtbar, wenn du es aufrufst.'),
('hilfe_charakter','Charakter & Inventar','Charakter-Menue mit F5 oder /charakter, Inventar mit F2 oder /inventar, Items mit F6 oder /items. Alles nur auf Aufruf - dauerhaft sichtbar ist nur das kleine HUD oben rechts (/hud oder F9).')
ON DUPLICATE KEY UPDATE `title`=VALUES(`title`),`body`=VALUES(`body`);

INSERT INTO `rp_migrations` (`version`) VALUES ('08_design_tasten')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);

-- Handy-Marken/Modelle: bekannte Marken/Modelle als Namen (Daniel-Wunsch),
-- Bilder sind eigene generische SVG-Handys ohne kopierte Marken-Logos.
-- Jedes Modell: Preis, Farbe/Design, Speicher, Kamera, Akku, eigener
-- Klingelton (Name + Tonfolge fuer WebAudio, keine fremden Audiodateien).
-- Besitz steht am Charakter (phone_model).
CREATE TABLE IF NOT EXISTS `rp_phone_models` (
    `model_key` VARCHAR(64) NOT NULL,
    `brand` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `price` DECIMAL(10,2) NOT NULL,
    `color` VARCHAR(64) NOT NULL DEFAULT 'Schwarz',
    `accent` VARCHAR(16) NOT NULL DEFAULT '#c9a227' COMMENT 'UI-Akzentfarbe als Hex',
    `storage_gb` INT UNSIGNED NOT NULL DEFAULT 64,
    `camera` VARCHAR(64) NOT NULL DEFAULT 'Standardkamera',
    `battery_mah` INT UNSIGNED NOT NULL DEFAULT 4000,
    `ringtone_name` VARCHAR(64) NOT NULL,
    `ringtone_pattern` VARCHAR(255) NOT NULL COMMENT 'Frequenzen in Hz, komma-getrennt, 0 = Pause',
    `image` VARCHAR(255) NOT NULL,
    `sort_order` INT UNSIGNED NOT NULL DEFAULT 100,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`model_key`),
    KEY `idx_phone_models_active` (`active`,`sort_order`,`price`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE `rp_characters`
    ADD COLUMN IF NOT EXISTS `phone_model` VARCHAR(64) NOT NULL DEFAULT 'nokia_g42' AFTER `phone`,
    ADD COLUMN IF NOT EXISTS `phone_battery` TINYINT UNSIGNED NOT NULL DEFAULT 100 AFTER `phone_model`;

INSERT INTO `rp_phone_models`
    (`model_key`,`brand`,`label`,`price`,`color`,`accent`,`storage_gb`,`camera`,`battery_mah`,`ringtone_name`,`ringtone_pattern`,`image`,`sort_order`) VALUES
('nokia_g42','Nokia','Nokia G42',179.00,'Grau','#9aa3a8',128,'50 MP Kamera',5000,'Nokia Klingelton','1318,1046,880,659,0,880','images/handy_nokia_g42.svg',10),
('samsung_galaxy_a55','Samsung','Samsung Galaxy A55',379.00,'Dunkelblau','#4d7dd1',128,'50 MP Kamera',5000,'Samsung Klingelton','1046,880,1046,1318,0,1046','images/handy_samsung_galaxy_a55.svg',20),
('motorola_edge_50','Motorola','Motorola Edge 50',449.00,'Grün','#57c46a',256,'50 MP Kamera',5000,'Motorola Klingelton','784,988,1174,0,988,784','images/handy_motorola_edge_50.svg',30),
('xiaomi_14','Xiaomi','Xiaomi 14',699.00,'Schwarz','#e8e8e8',256,'50 MP Leica-Kamera',4610,'Xiaomi Klingelton','880,1108,1318,1108,880,0','images/handy_xiaomi_14.svg',40),
('google_pixel_9','Google','Google Pixel 9',649.00,'Hellgrün','#8fd0a8',128,'50 MP Kamera',4700,'Pixel Klingelton','659,784,988,784,659,0','images/handy_google_pixel_9.svg',50),
('huawei_pura_70','Huawei','Huawei Pura 70',749.00,'Weiß','#f2f2f2',256,'50 MP Kamera',4900,'Huawei Klingelton','740,988,1244,988,740,0','images/handy_huawei_pura_70.svg',60),
('oneplus_12','OnePlus','OnePlus 12',699.00,'Schwarz','#e74c3c',256,'50 MP Hasselblad-Kamera',5400,'OnePlus Klingelton','988,1244,1480,1244,988,0','images/handy_oneplus_12.svg',70),
('iphone_15','Apple','iPhone 15',749.00,'Blau','#6db3e8',128,'48 MP Kamera',3349,'iPhone Klingelton','1174,880,1174,880,0,1174','images/handy_iphone_15.svg',80),
('samsung_galaxy_s24','Samsung','Samsung Galaxy S24',699.00,'Grau','#c9a227',256,'50 MP Kamera',4000,'Galaxy Klingelton','1318,1046,1318,1568,0,1318','images/handy_samsung_galaxy_s24.svg',90),
('iphone_16','Apple','iPhone 16',949.00,'Schwarz','#ffd94d',128,'48 MP Kamera',3561,'iPhone 16 Klingelton','1318,988,1318,988,0,1568','images/handy_iphone_16.svg',100)
ON DUPLICATE KEY UPDATE `brand`=VALUES(`brand`),`label`=VALUES(`label`),`price`=VALUES(`price`),
`color`=VALUES(`color`),`accent`=VALUES(`accent`),`storage_gb`=VALUES(`storage_gb`),
`camera`=VALUES(`camera`),`battery_mah`=VALUES(`battery_mah`),
`ringtone_name`=VALUES(`ringtone_name`),`ringtone_pattern`=VALUES(`ringtone_pattern`),
`image`=VALUES(`image`),`sort_order`=VALUES(`sort_order`),`active`=1;

-- Jedes Handy-Modell auch als Item mit eigenem generischem Bild.
INSERT INTO `rp_items` (`item_key`,`label`,`description`,`category`,`weight`,`price`,`sell_price`,`stackable`,`usable`,`need_type`,`need_amount`,`image`,`active`) VALUES
('handy_nokia_g42','Nokia G42','Grau, 128 GB, 50 MP Kamera, Klingelton Nokia Klingelton.','Alltag',195,179.00,54.00,0,1,NULL,0,'images/handy_nokia_g42.svg',1),
('handy_samsung_galaxy_a55','Samsung Galaxy A55','Dunkelblau, 128 GB, 50 MP Kamera, Klingelton Samsung Klingelton.','Alltag',195,379.00,114.00,0,1,NULL,0,'images/handy_samsung_galaxy_a55.svg',1),
('handy_motorola_edge_50','Motorola Edge 50','Grün, 256 GB, 50 MP Kamera, Klingelton Motorola Klingelton.','Alltag',195,449.00,135.00,0,1,NULL,0,'images/handy_motorola_edge_50.svg',1),
('handy_xiaomi_14','Xiaomi 14','Schwarz, 256 GB, 50 MP Leica-Kamera, Klingelton Xiaomi Klingelton.','Alltag',195,699.00,210.00,0,1,NULL,0,'images/handy_xiaomi_14.svg',1),
('handy_google_pixel_9','Google Pixel 9','Hellgrün, 128 GB, 50 MP Kamera, Klingelton Pixel Klingelton.','Alltag',195,649.00,195.00,0,1,NULL,0,'images/handy_google_pixel_9.svg',1),
('handy_huawei_pura_70','Huawei Pura 70','Weiß, 256 GB, 50 MP Kamera, Klingelton Huawei Klingelton.','Alltag',195,749.00,225.00,0,1,NULL,0,'images/handy_huawei_pura_70.svg',1),
('handy_oneplus_12','OnePlus 12','Schwarz, 256 GB, 50 MP Hasselblad-Kamera, Klingelton OnePlus Klingelton.','Alltag',195,699.00,210.00,0,1,NULL,0,'images/handy_oneplus_12.svg',1),
('handy_iphone_15','iPhone 15','Blau, 128 GB, 48 MP Kamera, Klingelton iPhone Klingelton.','Alltag',195,749.00,225.00,0,1,NULL,0,'images/handy_iphone_15.svg',1),
('handy_samsung_galaxy_s24','Samsung Galaxy S24','Grau, 256 GB, 50 MP Kamera, Klingelton Galaxy Klingelton.','Alltag',195,699.00,210.00,0,1,NULL,0,'images/handy_samsung_galaxy_s24.svg',1),
('handy_iphone_16','iPhone 16','Schwarz, 128 GB, 48 MP Kamera, Klingelton iPhone 16 Klingelton.','Alltag',195,949.00,285.00,0,1,NULL,0,'images/handy_iphone_16.svg',1)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`description`=VALUES(`description`),
`category`=VALUES(`category`),`weight`=VALUES(`weight`),`price`=VALUES(`price`),
`sell_price`=VALUES(`sell_price`),`image`=VALUES(`image`),`active`=1;

INSERT INTO `rp_settings` (`setting_key`,`value`,`value_type`,`description`) VALUES
('start_phone_model','nokia_g42','text','Start-Handy fuer neue Spieler (guenstigstes Modell)'),
('phone_tradein_percent','30','number','Handyladen: Altes Handy wird mit Prozent des Preises angerechnet'),
('phone_ringtone_volume','70','number','Klingelton-Lautstaerke in Prozent'),
('phone_ringtone_muted','0','bool','Klingelton stumm an/aus')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),`value_type`=VALUES(`value_type`),`description`=VALUES(`description`);

-- Bestehende Charaktere ohne Modell bekommen das Start-Handy.
UPDATE `rp_characters` SET `phone_model`='nokia_g42'
    WHERE `phone_model` IS NULL OR `phone_model`='';

INSERT INTO `rp_locations` (`loc_key`,`category`,`name`,`ref_id`,`x`,`y`,`z`,`heading`,`sprite`,`color`) VALUES
('handyladen','phoneshop','Handyladen Eisenach','',-180,-320,39,0,459,2)
ON DUPLICATE KEY UPDATE `category`=VALUES(`category`),`name`=VALUES(`name`),
`x`=VALUES(`x`),`y`=VALUES(`y`),`z`=VALUES(`z`),`active`=1;

INSERT INTO `rp_texts` (`text_key`,`title`,`body`) VALUES
('hilfe_handy','Handy','Handy mit Taste I oeffnen/schliessen (ESC schliesst), oder /handy. Dein Modell mit Farbe, Akku und Klingelton wird angezeigt. Neues Handy im Handyladen Eisenach kaufen: /handyladen. Anrufen, SMS, Posteingang, Apps und Notruf 110/112 im Handy.')
ON DUPLICATE KEY UPDATE `title`=VALUES(`title`),`body`=VALUES(`body`);

-- SIM-Karten: alle bekannten Anbieter als Namen (Daniel-Wunsch), keine
-- kopierten Logos. Jeder Anbieter mit Prepaid- und/oder Vertragstarifen,
-- Rufnummern-Vorwahl und Netzqualitaet/Empfang in Eisenach als Wert.
CREATE TABLE IF NOT EXISTS `rp_sim_providers` (
    `provider_key` VARCHAR(64) NOT NULL,
    `name` VARCHAR(64) NOT NULL,
    `prefixes` VARCHAR(128) NOT NULL COMMENT 'Vorwahlen, komma-getrennt',
    `network_quality` TINYINT UNSIGNED NOT NULL DEFAULT 80 COMMENT 'Empfang in Eisenach in Prozent',
    `color` VARCHAR(16) NOT NULL DEFAULT '#c9a227',
    `sort_order` INT UNSIGNED NOT NULL DEFAULT 100,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`provider_key`),
    KEY `idx_sim_providers_active` (`active`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `rp_sim_providers` (`provider_key`,`name`,`prefixes`,`network_quality`,`color`,`sort_order`) VALUES
('telekom','Telekom','0151,0160,0170,0171,0175',98,'#e20074',10),
('vodafone','Vodafone','0152,0162,0172,0173,0174',94,'#e60000',20),
('o2','O2','0157,0159,0176,0179',90,'#0019a5',30),
('einsundeins','1&1','0155,0156',88,'#003d8f',40),
('congstar','Congstar','0151,0160,0170',96,'#00a651',50),
('aldi_talk','Aldi Talk','0157,0176',90,'#00549f',60),
('lidl_connect','Lidl Connect','0152,0172',92,'#0050aa',70),
('blau','Blau','0157,0176',89,'#009ee3',80),
('simyo','Simyo','0157,0176',89,'#ff6600',90),
('freenet','Freenet','0151,0152,0157',91,'#7ab929',100)
ON DUPLICATE KEY UPDATE `name`=VALUES(`name`),`prefixes`=VALUES(`prefixes`),
`network_quality`=VALUES(`network_quality`),`color`=VALUES(`color`),
`sort_order`=VALUES(`sort_order`),`active`=1;

CREATE TABLE IF NOT EXISTS `rp_sim_plans` (
    `plan_key` VARCHAR(64) NOT NULL,
    `provider_key` VARCHAR(64) NOT NULL,
    `type` VARCHAR(24) NOT NULL COMMENT 'prepaid/vertrag',
    `label` VARCHAR(128) NOT NULL,
    `price` DECIMAL(10,2) NOT NULL DEFAULT 0.00 COMMENT 'Prepaid: Kaufpreis mit Guthaben, Vertrag: Anschlusspreis',
    `monthly_price` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `credit` DECIMAL(10,2) NOT NULL DEFAULT 0.00 COMMENT 'Startguthaben Prepaid',
    `data_gb` DECIMAL(8,2) NOT NULL DEFAULT 0,
    `minutes` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT '0 = Flat bei Vertrag, sonst inklusive',
    `sms` INT UNSIGNED NOT NULL DEFAULT 0,
    `flat_calls` TINYINT(1) NOT NULL DEFAULT 0,
    `flat_sms` TINYINT(1) NOT NULL DEFAULT 0,
    `min_term_months` INT UNSIGNED NOT NULL DEFAULT 0,
    `sort_order` INT UNSIGNED NOT NULL DEFAULT 100,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`plan_key`),
    KEY `idx_sim_plans_provider` (`provider_key`,`type`,`active`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `rp_sim_plans`
    (`plan_key`,`provider_key`,`type`,`label`,`price`,`monthly_price`,`credit`,`data_gb`,`minutes`,`sms`,`flat_calls`,`flat_sms`,`min_term_months`,`sort_order`) VALUES
('telekom_prepaid','telekom','prepaid','Telekom Prepaid',9.99,0,10.00,5,100,100,0,0,0,10),
('telekom_vertrag_m','telekom','vertrag','Telekom Vertrag M',0,39.99,0,25,0,0,1,1,24,11),
('telekom_vertrag_l','telekom','vertrag','Telekom Vertrag L',0,59.99,0,100,0,0,1,1,24,12),
('vodafone_prepaid','vodafone','prepaid','Vodafone Prepaid',9.99,0,10.00,6,100,100,0,0,0,20),
('vodafone_vertrag_m','vodafone','vertrag','Vodafone Vertrag M',0,34.99,0,25,0,0,1,1,24,21),
('vodafone_vertrag_xl','vodafone','vertrag','Vodafone Vertrag XL',0,59.99,0,150,0,0,1,1,24,22),
('o2_prepaid','o2','prepaid','O2 Prepaid',9.99,0,10.00,8,100,100,0,0,0,30),
('o2_vertrag_m','o2','vertrag','O2 Vertrag M',0,24.99,0,20,0,0,1,1,24,31),
('o2_vertrag_l','o2','vertrag','O2 Vertrag L',0,39.99,0,60,0,0,1,1,24,32),
('einsundeins_prepaid','einsundeins','prepaid','1&1 Prepaid',9.99,0,10.00,7,100,100,0,0,0,40),
('einsundeins_vertrag','einsundeins','vertrag','1&1 Vertrag M',0,24.99,0,25,0,0,1,1,24,41),
('congstar_prepaid','congstar','prepaid','Congstar Prepaid Basic',9.99,0,10.00,5,100,100,0,0,0,50),
('congstar_vertrag','congstar','vertrag','Congstar Vertrag M',0,24.99,0,20,0,0,1,1,24,51),
('aldi_talk_prepaid_basic','aldi_talk','prepaid','Aldi Talk Prepaid Basic',9.99,0,10.00,6,100,100,0,0,0,60),
('aldi_talk_prepaid_plus','aldi_talk','prepaid','Aldi Talk Prepaid Plus',14.99,0,15.00,15,300,300,0,0,0,61),
('lidl_connect_prepaid','lidl_connect','prepaid','Lidl Connect Prepaid',9.99,0,10.00,7,100,100,0,0,0,70),
('lidl_connect_vertrag','lidl_connect','vertrag','Lidl Connect Vertrag',0,19.99,0,15,0,0,1,1,24,71),
('blau_prepaid','blau','prepaid','Blau Prepaid',9.99,0,10.00,8,100,100,0,0,0,80),
('blau_vertrag','blau','vertrag','Blau Vertrag M',0,19.99,0,20,0,0,1,1,24,81),
('simyo_prepaid','simyo','prepaid','Simyo Prepaid',9.99,0,10.00,8,100,100,0,0,0,90),
('simyo_vertrag','simyo','vertrag','Simyo Vertrag',0,17.99,0,15,0,0,1,1,24,91),
('freenet_prepaid','freenet','prepaid','Freenet Prepaid',9.99,0,10.00,6,100,100,0,0,0,100),
('freenet_vertrag_xl','freenet','vertrag','Freenet Vertrag XL',0,59.99,0,120,0,0,1,1,24,101)
ON DUPLICATE KEY UPDATE `provider_key`=VALUES(`provider_key`),`type`=VALUES(`type`),
`label`=VALUES(`label`),`price`=VALUES(`price`),`monthly_price`=VALUES(`monthly_price`),
`credit`=VALUES(`credit`),`data_gb`=VALUES(`data_gb`),`minutes`=VALUES(`minutes`),
`sms`=VALUES(`sms`),`flat_calls`=VALUES(`flat_calls`),`flat_sms`=VALUES(`flat_sms`),
`min_term_months`=VALUES(`min_term_months`),`sort_order`=VALUES(`sort_order`),`active`=1;

-- SIM-Besitz je Charakter: Anbieter, Tarif, Rufnummer, Guthaben/Verbrauch,
-- Status, Abbuchung und Kuendigung. Ohne SIM keine Anrufe/SMS (Notruf immer).
CREATE TABLE IF NOT EXISTS `rp_player_sims` (
    `citizenid` VARCHAR(32) NOT NULL,
    `provider_key` VARCHAR(64) NOT NULL,
    `plan_key` VARCHAR(64) NOT NULL,
    `number` VARCHAR(24) NOT NULL,
    `credit` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `data_used_mb` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `minutes_used` INT UNSIGNED NOT NULL DEFAULT 0,
    `sms_used` INT UNSIGNED NOT NULL DEFAULT 0,
    `status` VARCHAR(24) NOT NULL DEFAULT 'aktiv' COMMENT 'aktiv/gesperrt/gekuendigt',
    `warnings` INT UNSIGNED NOT NULL DEFAULT 0,
    `started_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `next_billing_at` TIMESTAMP NULL,
    `contract_end_at` TIMESTAMP NULL,
    `cancel_at` TIMESTAMP NULL,
    `last_billing_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`),
    UNIQUE KEY `uq_sim_number` (`number`),
    KEY `idx_sim_billing` (`status`,`next_billing_at`),
    KEY `idx_sim_provider` (`provider_key`,`plan_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `rp_settings` (`setting_key`,`value`,`value_type`,`description`) VALUES
('sim_call_cost_per_minute','0.09','number','Prepaid: Kosten pro Anrufminute in Euro'),
('sim_sms_cost','0.09','number','Prepaid: Kosten pro SMS in Euro'),
('sim_data_per_call_mb','1','number','Datenverbrauch pro Anruf in MB'),
('sim_data_per_sms_mb','0.01','number','Datenverbrauch pro SMS in MB'),
('sim_billing_days','30','number','Vertrag: Abbuchung alle X Tage (RP-Monat)'),
('sim_topup_amounts','10,20,50','text','Prepaid-Aufladebetraege in Euro')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),`value_type`=VALUES(`value_type`),`description`=VALUES(`description`);

-- Bestehende Charaktere behalten ihre Nummer als Aldi-Talk-Prepaid,
-- neue Spieler kaufen ihre SIM im Handyladen.
INSERT IGNORE INTO `rp_player_sims` (`citizenid`,`provider_key`,`plan_key`,`number`,`credit`,`status`)
SELECT `citizenid`,'aldi_talk','aldi_talk_prepaid_basic',`phone`,10.00,'aktiv'
FROM `rp_characters` WHERE `phone` IS NOT NULL AND `phone` <> '';

INSERT INTO `rp_texts` (`text_key`,`title`,`body`) VALUES
('hilfe_sim','SIM-Karte','SIM im Handyladen Eisenach kaufen (/handyladen): Anbieter Telekom, Vodafone, O2, 1&1, Aldi Talk, Lidl Connect, Congstar, Blau, Simyo, Freenet - Prepaid oder Vertrag. Ohne SIM keine Anrufe/SMS, Notruf 110/112 geht immer. Prepaid aufladen im Handyladen, Vertrag wird monatlich vom Konto abgebucht. Anzeige mit Taste I.')
ON DUPLICATE KEY UPDATE `title`=VALUES(`title`),`body`=VALUES(`body`);
