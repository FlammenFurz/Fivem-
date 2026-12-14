-- Eisenach RP v5: Gotha als zweite Stadt (alles per Datenbank).
-- Gotha liegt thematisch auf der GTA-Karte im Gebiet Sandy Shores/Blaine
-- County (umbenannte Orte, keine echte Gotha-Karte, kein MLO).
-- Neuinstallation: nach 01/02/03/04/05 importieren. Update von v4: nur diese Datei.
-- Wiederholbar (IF NOT EXISTS / ON DUPLICATE KEY UPDATE).
SET NAMES utf8mb4;
SET time_zone = '+01:00';

CREATE TABLE IF NOT EXISTS `rp_cities` (
    `city_key` VARCHAR(64) NOT NULL, `name` VARCHAR(128) NOT NULL,
    `description` VARCHAR(512) NOT NULL DEFAULT '',
    `center_x` DOUBLE NOT NULL, `center_y` DOUBLE NOT NULL, `center_z` DOUBLE NOT NULL,
    `radius` DOUBLE NOT NULL DEFAULT 1000, `is_capital` TINYINT(1) NOT NULL DEFAULT 0,
    `sort_order` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`city_key`), KEY `idx_cities_active` (`active`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_city_services` (
    `city_key` VARCHAR(64) NOT NULL, `agency` VARCHAR(32) NOT NULL,
    `label` VARCHAR(191) NOT NULL, `loc_key` VARCHAR(64) NOT NULL DEFAULT '',
    `description` VARCHAR(255) NOT NULL DEFAULT '',
    PRIMARY KEY (`city_key`,`agency`), KEY `idx_city_services_agency` (`agency`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_transport_routes` (
    `route_key` VARCHAR(64) NOT NULL, `label` VARCHAR(191) NOT NULL,
    `transport_type` VARCHAR(32) NOT NULL COMMENT 'bus/taxi/strassenbahn',
    `from_city` VARCHAR(64) NOT NULL, `to_city` VARCHAR(64) NOT NULL,
    `from_loc` VARCHAR(64) NOT NULL, `to_loc` VARCHAR(64) NOT NULL,
    `price` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `duration_sec` INT UNSIGNED NOT NULL DEFAULT 60,
    `driver_job` VARCHAR(64) NOT NULL DEFAULT '',
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`route_key`), KEY `idx_routes_from` (`from_city`,`active`),
    KEY `idx_routes_to` (`to_city`,`active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_transport_trips` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL, `route_key` VARCHAR(64) NOT NULL,
    `price` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `paid_with` VARCHAR(32) NOT NULL DEFAULT 'bargeld' COMMENT 'bargeld/fahrkarte',
    `status` VARCHAR(32) NOT NULL DEFAULT 'unterwegs' COMMENT 'unterwegs/angekommen/abgebrochen',
    `started_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `arrived_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`), KEY `idx_trips_citizen` (`citizenid`,`started_at`),
    KEY `idx_trips_route` (`route_key`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE `rp_locations`
    ADD COLUMN IF NOT EXISTS `city_key` VARCHAR(64) NOT NULL DEFAULT 'eisenach',
    ADD INDEX IF NOT EXISTS `idx_locations_city` (`city_key`,`category`,`active`);
ALTER TABLE `rp_houses`
    ADD COLUMN IF NOT EXISTS `city_key` VARCHAR(64) NOT NULL DEFAULT 'eisenach',
    ADD INDEX IF NOT EXISTS `idx_houses_city` (`city_key`,`district`);
ALTER TABLE `rp_house_requests`
    ADD COLUMN IF NOT EXISTS `city_key` VARCHAR(64) NOT NULL DEFAULT 'eisenach';
ALTER TABLE `rp_dispatch_calls`
    ADD COLUMN IF NOT EXISTS `city_key` VARCHAR(64) NOT NULL DEFAULT 'eisenach',
    ADD COLUMN IF NOT EXISTS `city_name` VARCHAR(128) NOT NULL DEFAULT 'Eisenach',
    ADD COLUMN IF NOT EXISTS `station_label` VARCHAR(191) NOT NULL DEFAULT '',
    ADD INDEX IF NOT EXISTS `idx_dispatch_city` (`city_key`,`agency`,`status`);

INSERT INTO `rp_cities` (`city_key`,`name`,`description`,`center_x`,`center_y`,`center_z`,`radius`,`is_capital`,`sort_order`) VALUES
('eisenach','Eisenach','Hauptstadt der Region: Wartburg, Opel-Werk, Polizei und St. Georg Klinikum.',-552,-190,38,2200,1,1),
('gotha','Gotha','Zweite Stadt der Region: Schloss Friedenstein, Hauptmarkt, Bahnhof, Polizeiinspektion als Aussenstelle und Helios Klinikum Gotha. Thematisch auf der GTA-Karte (Sandy Shores/Blaine County) platziert.',1968,3748,32,950,0,2)
ON DUPLICATE KEY UPDATE `name`=VALUES(`name`),`description`=VALUES(`description`),
`center_x`=VALUES(`center_x`),`center_y`=VALUES(`center_y`),`center_z`=VALUES(`center_z`),
`radius`=VALUES(`radius`),`is_capital`=VALUES(`is_capital`),`sort_order`=VALUES(`sort_order`),`active`=1;

UPDATE `rp_locations` SET `city_key`='eisenach' WHERE `city_key`='' OR `city_key` IS NULL;
UPDATE `rp_houses` SET `city_key`='eisenach' WHERE `city_key`='' OR `city_key` IS NULL;

-- Gothaer Orte/Blips und Dienstpunkte. Kategorien steuern die Resources:
-- place=Blip/Stadtmenue, shop/bank/garage/dealer/workshop/jobcenter/makler/
-- clothing=Interaktionspunkte, duty=Dienstbeginn fuer den Job in ref_id.
INSERT INTO `rp_locations` (`loc_key`,`category`,`name`,`ref_id`,`x`,`y`,`z`,`heading`,`sprite`,`color`,`city_key`) VALUES
('gotha_schloss','place','Schloss Friedenstein Gotha','',2445,3860,38,220,486,46,'gotha'),
('gotha_hauptmarkt','place','Hauptmarkt Gotha','',1968,3748,32.2,0,419,5,'gotha'),
('gotha_bahnhof','place','Bahnhof Gotha','',1748,3538,35,90,357,5,'gotha'),
('gotha_polizei','place','Polizeiinspektion Gotha (Aussenstelle)','',1853,3689,34.3,0,60,3,'gotha'),
('gotha_klinikum','place','Helios Klinikum Gotha','',1815,3648,34,0,61,1,'gotha'),
('gotha_rathaus','place','Rathaus Gotha','',1935,3775,32.5,0,419,2,'gotha'),
('gotha_tram','place','Thueringerwaldbahn Haltestelle Hauptmarkt Gotha','',1905,3718,32.5,0,513,2,'gotha'),
('gotha_arbeitsagentur','jobcenter','Arbeitsagentur Gotha (Aussenstelle)','',2005,3705,32.5,0,351,2,'gotha'),
('gotha_autohaus','dealer','Autohaus Gotha','gotha',1720,3610,35,0,225,2,'gotha'),
('gotha_werkstatt','workshop','Werkstatt Gotha','gotha',1705,3665,35,0,446,5,'gotha'),
('garage_gotha_bahnhof','garage','Garage Bahnhof Gotha','gotha_bahnhof',1765,3560,35,0,357,2,'gotha'),
('garage_gotha_hauptmarkt','garage','Garage Hauptmarkt Gotha','gotha_hauptmarkt',1985,3765,32.2,0,357,2,'gotha'),
('shop_gotha_supermarkt','shop','Supermarkt Gotha','gotha_supermarkt',2025,3745,32.5,0,52,2,'gotha'),
('shop_gotha_tankstelle','shop','Tankstelle Gotha','gotha_tankstelle',1690,3590,35,0,52,2,'gotha'),
('shop_gotha_kiosk','shop','Kiosk Bahnhof Gotha','gotha_kiosk',1755,3525,35,0,52,2,'gotha'),
('bank_gotha','bank','Sparkasse Gotha','',1950,3730,32.2,0,108,2,'gotha'),
('kleidung_gotha','clothing','Kleidungsgeschaeft Gotha','',1995,3760,32.5,0,73,6,'gotha'),
('makler_gotha','makler','Immobilien Gotha','',1920,3790,32.5,0,374,2,'gotha'),
('duty_gotha_police','duty','Polizeiinspektion Gotha','police',1853,3689,34.3,0,60,3,'gotha'),
('duty_gotha_ambulance','duty','Helios Klinikum Gotha','ambulance',1815,3648,34,0,61,1,'gotha'),
('duty_gotha_feuerwehr','duty','Feuerwehr Gotha','feuerwehr',1880,3620,34,0,436,1,'gotha'),
('duty_gotha_taxi','duty','Taxi Gotha (Bahnhof)','taxi',1748,3538,35,0,198,5,'gotha'),
('duty_gotha_bus','duty','Bus Gotha (Bahnhof)','bus',1748,3538,35,0,513,2,'gotha'),
('duty_gotha_mechanic','duty','Werkstatt Gotha','mechanic',1705,3665,35,0,446,5,'gotha')
ON DUPLICATE KEY UPDATE `category`=VALUES(`category`),`name`=VALUES(`name`),`ref_id`=VALUES(`ref_id`),
`x`=VALUES(`x`),`y`=VALUES(`y`),`z`=VALUES(`z`),`heading`=VALUES(`heading`),
`sprite`=VALUES(`sprite`),`color`=VALUES(`color`),`city_key`=VALUES(`city_key`),`active`=1;

INSERT INTO `rp_city_services` (`city_key`,`agency`,`label`,`loc_key`,`description`) VALUES
('eisenach','police','Polizei Eisenach','polizei','Hauptwache Eisenach, Leitstelle 110'),
('eisenach','rettung','Rettungsdienst/Feuerwehr Eisenach (St. Georg Klinikum)','klinikum','Leitstelle 112 Eisenach'),
('gotha','police','Polizeiinspektion Gotha (Aussenstelle)','gotha_polizei','Zustaendig fuer Notrufe 110 aus Gotha'),
('gotha','rettung','Helios Klinikum Gotha / Rettung Gotha','gotha_klinikum','Zustaendig fuer Notrufe 112 aus Gotha')
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`loc_key`=VALUES(`loc_key`),`description`=VALUES(`description`);

UPDATE `rp_agencies` SET `label`='Polizei Eisenach/Gotha' WHERE `number`='110';
UPDATE `rp_agencies` SET `label`='Rettungsdienst/Feuerwehr Eisenach/Gotha' WHERE `number`='112';

-- Verbindung Eisenach <-> Gotha: Bus, Taxi und Thueringerwaldbahn in Gotha.
INSERT INTO `rp_transport_routes`
    (`route_key`,`label`,`transport_type`,`from_city`,`to_city`,`from_loc`,`to_loc`,`price`,`duration_sec`,`driver_job`) VALUES
('bus_eisenach_gotha','Bus Eisenach Bahnhof -> Gotha Bahnhof','bus','eisenach','gotha','bahnhof','gotha_bahnhof',12.00,90,'bus'),
('bus_gotha_eisenach','Bus Gotha Bahnhof -> Eisenach Bahnhof','bus','gotha','eisenach','gotha_bahnhof','bahnhof',12.00,90,'bus'),
('taxi_eisenach_gotha','Taxi Eisenach Bahnhof -> Gotha Hauptmarkt','taxi','eisenach','gotha','bahnhof','gotha_hauptmarkt',85.00,45,'taxi'),
('taxi_gotha_eisenach','Taxi Gotha Hauptmarkt -> Eisenach Bahnhof','taxi','gotha','eisenach','gotha_hauptmarkt','bahnhof',85.00,45,'taxi'),
('tram_gotha_schloss','Thueringerwaldbahn Hauptmarkt -> Schloss Friedenstein','strassenbahn','gotha','gotha','gotha_tram','gotha_schloss',4.00,30,'bus'),
('tram_gotha_hauptmarkt','Thueringerwaldbahn Schloss Friedenstein -> Hauptmarkt','strassenbahn','gotha','gotha','gotha_schloss','gotha_tram',4.00,30,'bus')
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`transport_type`=VALUES(`transport_type`),
`from_city`=VALUES(`from_city`),`to_city`=VALUES(`to_city`),`from_loc`=VALUES(`from_loc`),
`to_loc`=VALUES(`to_loc`),`price`=VALUES(`price`),`duration_sec`=VALUES(`duration_sec`),
`driver_job`=VALUES(`driver_job`),`active`=1;

-- 24 kaufbare Gothaer Haeuser (alle Haeuser bleiben kaufbar, inkl. /hauskauf).
INSERT INTO `rp_houses` (`address`,`district`,`city_key`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES
('Hauptmarkt 1, Altstadt Gotha, Gotha','Altstadt Gotha','gotha',420000.00,2,1,1920,3780,34,504.00),
('Friedensteinstraße 2, Altstadt Gotha, Gotha','Altstadt Gotha','gotha',438000.00,3,0,1975,3780,34,525.60),
('Bahnhofstraße 3, Altstadt Gotha, Gotha','Altstadt Gotha','gotha',456000.00,4,1,2030,3780,34,547.20),
('Erfurter Straße 4, Altstadt Gotha, Gotha','Altstadt Gotha','gotha',474000.00,5,0,1920,3850,34,568.80),
('Gartenstraße 5, Altstadt Gotha, Gotha','Altstadt Gotha','gotha',492000.00,6,1,1975,3850,34,590.40),
('Schloßberg 6, Altstadt Gotha, Gotha','Altstadt Gotha','gotha',510000.00,2,0,2030,3850,34,612.00),
('Hauptmarkt 1, Schlossviertel Gotha, Gotha','Schlossviertel Gotha','gotha',560000.00,2,1,2320,3810,34,672.00),
('Friedensteinstraße 2, Schlossviertel Gotha, Gotha','Schlossviertel Gotha','gotha',578000.00,3,0,2375,3810,34,693.60),
('Bahnhofstraße 3, Schlossviertel Gotha, Gotha','Schlossviertel Gotha','gotha',596000.00,4,1,2430,3810,34,715.20),
('Erfurter Straße 4, Schlossviertel Gotha, Gotha','Schlossviertel Gotha','gotha',614000.00,5,0,2320,3880,34,736.80),
('Gartenstraße 5, Schlossviertel Gotha, Gotha','Schlossviertel Gotha','gotha',632000.00,6,1,2375,3880,34,758.40),
('Schloßberg 6, Schlossviertel Gotha, Gotha','Schlossviertel Gotha','gotha',650000.00,2,0,2430,3880,34,780.00),
('Hauptmarkt 1, Bahnhofsviertel Gotha, Gotha','Bahnhofsviertel Gotha','gotha',260000.00,2,1,1780,3580,34,312.00),
('Friedensteinstraße 2, Bahnhofsviertel Gotha, Gotha','Bahnhofsviertel Gotha','gotha',278000.00,3,0,1835,3580,34,333.60),
('Bahnhofstraße 3, Bahnhofsviertel Gotha, Gotha','Bahnhofsviertel Gotha','gotha',296000.00,4,1,1890,3580,34,355.20),
('Erfurter Straße 4, Bahnhofsviertel Gotha, Gotha','Bahnhofsviertel Gotha','gotha',314000.00,5,0,1780,3650,34,376.80),
('Gartenstraße 5, Bahnhofsviertel Gotha, Gotha','Bahnhofsviertel Gotha','gotha',332000.00,6,1,1835,3650,34,398.40),
('Schloßberg 6, Bahnhofsviertel Gotha, Gotha','Bahnhofsviertel Gotha','gotha',350000.00,2,0,1890,3650,34,420.00),
('Hauptmarkt 1, Weststadt Gotha, Gotha','Weststadt Gotha','gotha',300000.00,2,1,1680,3750,34,360.00),
('Friedensteinstraße 2, Weststadt Gotha, Gotha','Weststadt Gotha','gotha',318000.00,3,0,1735,3750,34,381.60),
('Bahnhofstraße 3, Weststadt Gotha, Gotha','Weststadt Gotha','gotha',336000.00,4,1,1790,3750,34,403.20),
('Erfurter Straße 4, Weststadt Gotha, Gotha','Weststadt Gotha','gotha',354000.00,5,0,1680,3820,34,424.80),
('Gartenstraße 5, Weststadt Gotha, Gotha','Weststadt Gotha','gotha',372000.00,6,1,1735,3820,34,446.40),
('Schloßberg 6, Weststadt Gotha, Gotha','Weststadt Gotha','gotha',390000.00,2,0,1790,3820,34,468.00)
ON DUPLICATE KEY UPDATE `district`=VALUES(`district`),`city_key`=VALUES(`city_key`),
`price`=VALUES(`price`),`rooms`=VALUES(`rooms`),`garage`=VALUES(`garage`),
`x`=VALUES(`x`),`y`=VALUES(`y`),`z`=VALUES(`z`),`monthly_costs`=VALUES(`monthly_costs`);

-- Neue Items nur mit Bild (SVG in eisenach_items/html/images/).
INSERT INTO `rp_items` (`item_key`,`label`,`description`,`category`,`weight`,`price`,`sell_price`,`stackable`,`usable`,`need_type`,`need_amount`,`image`,`active`) VALUES
('andenken_friedenstein','Schloss-Friedenstein-Andenken','Erinnerung an Schloss Friedenstein in Gotha.','Sonstiges',200,12.00,5.00,1,0,NULL,0,'images/andenken_friedenstein.svg',1),
('fahrkarte_eisenach_gotha','Fahrkarte Eisenach-Gotha','Gueltig fuer eine Busfahrt zwischen Eisenach und Gotha.','Alltag',20,12.00,0.00,1,1,NULL,0,'images/fahrkarte_eisenach_gotha.svg',1)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`description`=VALUES(`description`),`category`=VALUES(`category`),
`weight`=VALUES(`weight`),`price`=VALUES(`price`),`sell_price`=VALUES(`sell_price`),
`stackable`=VALUES(`stackable`),`usable`=VALUES(`usable`),`image`=VALUES(`image`),`active`=1;

-- Gothaer Shops (Sortiment/Preise/Bestand in SQL, Namen/Bilder aus rp_items).
INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`,`stock`) VALUES
('gotha_supermarkt','wasser','Wasserflasche',0.90,100),
('gotha_supermarkt','brot','Brot',2.20,100),
('gotha_supermarkt','apfel','Apfel',0.60,100),
('gotha_supermarkt','fertiggericht','Fertiggericht',4.50,100),
('gotha_supermarkt','andenken_friedenstein','Schloss-Friedenstein-Andenken',12.00,50),
('gotha_tankstelle','wasser','Wasserflasche',1.50,100),
('gotha_tankstelle','schokoriegel','Schokoriegel',1.30,100),
('gotha_tankstelle','kaffee','Kaffee to go',2.80,100),
('gotha_tankstelle','benzin_kanister','Benzinkanister',25.00,30),
('gotha_kiosk','wasser','Wasserflasche',1.20,100),
('gotha_kiosk','broetchen','Belegtes Brötchen',0.80,100),
('gotha_kiosk','kaffee','Kaffee to go',2.50,100),
('gotha_kiosk','fahrkarte_eisenach_gotha','Fahrkarte Eisenach-Gotha',12.00,100)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`price`=VALUES(`price`),`stock`=VALUES(`stock`);
-- Fahrkarte auch am Eisenacher Bahnhofskiosk.
INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`,`stock`) VALUES
('kiosk','fahrkarte_eisenach_gotha','Fahrkarte Eisenach-Gotha',12.00,100)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`price`=VALUES(`price`),`stock`=VALUES(`stock`);

INSERT INTO `rp_leases_catalog` (`lease_key`,`label`,`rent`) VALUES
('supermarkt_gotha','Supermarkt Gotha',3500),
('tankstelle_gotha','Tankstelle Gotha',2600),
('werkstatt_gotha','Werkstatt Gotha',2200),
('kiosk_gotha','Kiosk Bahnhof Gotha',1000)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`rent`=VALUES(`rent`),`active`=1;

INSERT INTO `rp_settings` (`setting_key`,`value`,`value_type`,`description`) VALUES
('transport_ticket_item','fahrkarte_eisenach_gotha','text','Item, das eine Busfahrt Eisenach-Gotha bezahlt'),
('transport_departure_distance','12','number','Maximale Entfernung zur Abfahrtshaltestelle in Metern'),
('transport_cooldown_sec','30','number','Cooldown zwischen Fahrten in Sekunden'),
('city_outskirts_suffix','Umland','text','Zusatz, wenn ein Notruf ausserhalb der Stadtgebiete kommt')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),`value_type`=VALUES(`value_type`),`description`=VALUES(`description`);

INSERT INTO `rp_texts` (`text_key`,`title`,`body`) VALUES
('hilfe_staedte','Staedte: Eisenach & Gotha','/stadt zeigt beide Staedte mit Orten und Wegpunkten, /gotha nur Gotha. Bus/Taxi zwischen Eisenach Bahnhof und Gotha: /verbindung. Haeuser in Gotha: /haeuserliste gotha, Kauf wie in Eisenach, /hauskauf geht auch in Gotha.'),
('hilfe_gotha','Gotha','Schloss Friedenstein, Hauptmarkt, Bahnhof Gotha, Polizeiinspektion Gotha (Aussenstelle), Helios Klinikum Gotha, Rathaus, Thueringerwaldbahn, Arbeitsagentur-Aussenstelle, Autohaus/Werkstatt, Shops und Tankstelle. Notruf 110/112 aus Gotha geht an die Gothaer Stellen.')
ON DUPLICATE KEY UPDATE `title`=VALUES(`title`),`body`=VALUES(`body`);

DELETE FROM `rp_announcements` WHERE `sort_order` IN (7, 8);
INSERT INTO `rp_announcements` (`body`,`sort_order`) VALUES
('Neu: Gotha ist die zweite Stadt! /gotha zeigt alle Orte, Bus ab Eisenach Bahnhof mit /verbindung.',7),
('Haeuser in Gotha sind kaufbar: /haeuserliste gotha. Notruf aus Gotha geht an Polizeiinspektion/Helios Klinikum Gotha.',8);

INSERT INTO `rp_migrations` (`version`) VALUES ('06_gotha')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);
