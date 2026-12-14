-- Eisenach RP v4: Opel-Produktionskette, Fahrzeuge/Garagen, Polizei-MDT.
-- Neuinstallation: nach 01/02/03/04 importieren. Update von v3: nur diese Datei.
-- Wiederholbar (IF NOT EXISTS / ON DUPLICATE KEY UPDATE). Alles per Datenbank.
SET NAMES utf8mb4;
SET time_zone = '+01:00';

-- Produktionsstationen: Reihenfolge, Ort, Mindest-Rang, Dauer, Belohnung,
-- Handwerk-XP und Ausschuss-Chance stehen komplett in SQL.
CREATE TABLE IF NOT EXISTS `rp_production_stations` (
    `station_key` VARCHAR(64) NOT NULL,
    `job` VARCHAR(64) NOT NULL DEFAULT 'opel',
    `sort_order` INT UNSIGNED NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `description` VARCHAR(255) NOT NULL DEFAULT '',
    `x` DOUBLE NOT NULL, `y` DOUBLE NOT NULL, `z` DOUBLE NOT NULL,
    `heading` DOUBLE NOT NULL DEFAULT 0,
    `min_grade` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `duration_sec` INT UNSIGNED NOT NULL DEFAULT 20,
    `reward` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `xp` INT UNSIGNED NOT NULL DEFAULT 10,
    `skill` VARCHAR(64) NOT NULL DEFAULT 'handwerk',
    `defect_chance` INT UNSIGNED NOT NULL DEFAULT 10 COMMENT 'Prozent, sinkt mit Rang',
    `is_delivery` TINYINT(1) NOT NULL DEFAULT 0,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`station_key`),
    UNIQUE KEY `uq_job_order` (`job`,`sort_order`),
    KEY `idx_stations_job` (`job`,`active`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Fortschritt pro Spieler: aktuelle Station, fertige Fahrzeuge, Qualitaet,
-- Ausschuss und Schicht-Zaehler fuer den Schichtbonus.
CREATE TABLE IF NOT EXISTS `rp_production_progress` (
    `citizenid` VARCHAR(32) NOT NULL,
    `job` VARCHAR(64) NOT NULL DEFAULT 'opel',
    `current_step` INT UNSIGNED NOT NULL DEFAULT 1 COMMENT 'naechste Station (sort_order)',
    `vehicles_completed` INT UNSIGNED NOT NULL DEFAULT 0,
    `stations_completed` INT UNSIGNED NOT NULL DEFAULT 0,
    `quality_sum` INT UNSIGNED NOT NULL DEFAULT 0,
    `defects` INT UNSIGNED NOT NULL DEFAULT 0,
    `shift_vehicles` INT UNSIGNED NOT NULL DEFAULT 0,
    `shift_earnings` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    `shift_bonus_paid` TINYINT(1) NOT NULL DEFAULT 0,
    `shift_started_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`,`job`),
    KEY `idx_progress_job` (`job`,`shift_vehicles`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_production_log` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `station_key` VARCHAR(64) NOT NULL,
    `quality` INT UNSIGNED NOT NULL DEFAULT 100,
    `defect` TINYINT(1) NOT NULL DEFAULT 0,
    `reward` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_prodlog_citizen` (`citizenid`,`created_at`),
    KEY `idx_prodlog_station` (`station_key`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- MDT-Vertiefung: Notizen zur Buergerakte und Fahrzeug-Fahndungsflags.
CREATE TABLE IF NOT EXISTS `rp_mdt_notes` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `subject_citizenid` VARCHAR(32) NOT NULL,
    `author_citizenid` VARCHAR(32) NOT NULL,
    `note` VARCHAR(512) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_mdt_notes_subject` (`subject_citizenid`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `rp_vehicle_flags` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `plate` VARCHAR(16) NOT NULL,
    `flag` VARCHAR(32) NOT NULL COMMENT 'gestohlen/gesucht/kontrolle',
    `reason` VARCHAR(255) NOT NULL DEFAULT '',
    `author_citizenid` VARCHAR(32) NOT NULL,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `cleared_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`),
    KEY `idx_vehicle_flags_plate` (`plate`,`active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Fahrzeug-Servicehistorie (Werkstatt, Garagenwechsel, Umbenennung).
CREATE TABLE IF NOT EXISTS `rp_vehicle_service_log` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `vehicle_id` INT UNSIGNED NOT NULL,
    `plate` VARCHAR(16) NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `service` VARCHAR(64) NOT NULL,
    `detail` VARCHAR(255) NOT NULL DEFAULT '',
    `cost` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_service_vehicle` (`vehicle_id`,`created_at`),
    KEY `idx_service_plate` (`plate`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE `rp_mdt_reports`
    ADD COLUMN IF NOT EXISTS `status` VARCHAR(32) NOT NULL DEFAULT 'offen',
    ADD COLUMN IF NOT EXISTS `priority` TINYINT UNSIGNED NOT NULL DEFAULT 2 COMMENT '1 hoch, 2 normal, 3 niedrig',
    ADD COLUMN IF NOT EXISTS `plate` VARCHAR(16) NULL,
    ADD INDEX IF NOT EXISTS `idx_mdt_reports_status` (`status`,`priority`,`created_at`);

ALTER TABLE `rp_player_vehicles`
    ADD COLUMN IF NOT EXISTS `nickname` VARCHAR(64) NULL,
    ADD COLUMN IF NOT EXISTS `last_service_at` TIMESTAMP NULL;

-- Die 7 Stationen der Opel-Produktionskette (Orte rund ums Opel-Werk).
INSERT INTO `rp_production_stations`
    (`station_key`,`job`,`sort_order`,`label`,`description`,`x`,`y`,`z`,`heading`,`min_grade`,`duration_sec`,`reward`,`xp`,`skill`,`defect_chance`,`is_delivery`) VALUES
('opel_lager','opel',1,'Teile aus Lager holen','Teilesatz fuer das naechste Fahrzeug zusammenstellen.',1086,-1992,30,90,0,15,25,10,'handwerk',5,0),
('opel_karosserie','opel',2,'Karosserie montieren','Karosserie auf dem Foerderband montieren.',1094,-1996,30,90,0,25,45,15,'handwerk',10,0),
('opel_motor','opel',3,'Motor einbauen','Motor einsetzen und anschliessen.',1102,-2000,30,90,1,30,60,20,'handwerk',12,0),
('opel_raeder','opel',4,'Raeder montieren','Vier Raeder montieren und Drehmoment pruefen.',1110,-2004,30,90,0,20,40,12,'handwerk',8,0),
('opel_lack','opel',5,'Lackierung pruefen','Lack auf Fehler pruefen und polieren.',1118,-2008,30,90,1,20,45,15,'handwerk',10,0),
('opel_endkontrolle','opel',6,'Endkontrolle','Fahrzeug komplett pruefen und freigeben.',1126,-2012,30,90,2,25,70,25,'handwerk',6,0),
('opel_auslieferung','opel',7,'Auf Auslieferungsplatz fahren','Fertiges Fahrzeug auf den Auslieferungsplatz fahren.',1140,-2025,30,90,0,10,80,20,'fahren',3,1)
ON DUPLICATE KEY UPDATE `sort_order`=VALUES(`sort_order`),`label`=VALUES(`label`),
`description`=VALUES(`description`),`x`=VALUES(`x`),`y`=VALUES(`y`),`z`=VALUES(`z`),
`heading`=VALUES(`heading`),`min_grade`=VALUES(`min_grade`),
`duration_sec`=VALUES(`duration_sec`),`reward`=VALUES(`reward`),`xp`=VALUES(`xp`),
`skill`=VALUES(`skill`),`defect_chance`=VALUES(`defect_chance`),
`is_delivery`=VALUES(`is_delivery`),`active`=1;

INSERT INTO `rp_settings` (`setting_key`,`value`,`value_type`,`description`) VALUES
('opel_shift_goal_vehicles','3','number','Opel Schichtziel: Fahrzeuge pro Schicht'),
('opel_shift_bonus','250','number','Opel Schichtbonus bei Zielerreichung'),
('opel_quality_bonus_threshold','90','number','Opel Qualitaetsbonus ab Durchschnittsqualitaet'),
('opel_quality_bonus','100','number','Opel Qualitaetsbonus pro Fahrzeug'),
('opel_defect_penalty_percent','50','number','Opel Ausschuss: Belohnung wird um Prozent gekuerzt'),
('opel_station_distance','5','number','Opel Station: maximale Entfernung in Metern'),
('opel_finished_model','asea','text','Opel fertiges Fahrzeug-Modell (GTA-Modellname)'),
('garage_transfer_fee','50','number','Garagenwechsel Gebuehr'),
('mdt_max_notes','20','number','MDT: maximale Notizen in der Anzeige')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),`value_type`=VALUES(`value_type`),`description`=VALUES(`description`);

INSERT INTO `rp_texts` (`text_key`,`title`,`body`) VALUES
('hilfe_opel','Opel-Werk Eisenach','Dienst am Werk mit /dienst starten. Produktionskette mit /opel ansehen, naechste Station ist markiert. Stationen der Reihe nach abarbeiten: Teile holen, Karosserie, Motor, Raeder, Lack, Endkontrolle, Auslieferung. Schichtziel und Bonus zeigt /schichtziel.'),
('hilfe_jobs','Jobs','/dienst /arbeit /jobhilfe /skills /zweitjob - Opel: /opel fuer die Produktionskette')
ON DUPLICATE KEY UPDATE `title`=VALUES(`title`),`body`=VALUES(`body`);

INSERT INTO `rp_locations` (`loc_key`,`category`,`name`,`ref_id`,`x`,`y`,`z`,`heading`,`sprite`,`color`) VALUES
('opel_auslieferung','place','Opel Auslieferungsplatz','',1140,-2025,30,90,446,2)
ON DUPLICATE KEY UPDATE `category`=VALUES(`category`),`name`=VALUES(`name`),`x`=VALUES(`x`),`y`=VALUES(`y`),`z`=VALUES(`z`),`active`=1;

-- /arbeit verweist beim Opel-Job auf die Produktionskette.
UPDATE `rp_job_tasks` SET `label`='Produktionskette Opel-Werk (/opel)', `reward`=0 WHERE `job`='opel';

DELETE FROM `rp_announcements` WHERE `sort_order` = 6;
INSERT INTO `rp_announcements` (`body`,`sort_order`) VALUES
('Opel-Werk Eisenach sucht Produktionshelfer: Produktionskette mit /opel, Schichtbonus inklusive!',6);

INSERT INTO `rp_migrations` (`version`) VALUES ('05_opel_produktion')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);
