-- Eisenach RP v6: Fraktionen nur per /fraktion, normale Jobs per Jobcenter.
-- Neuinstallation: nach 01-06 importieren. Update von v5: nur diese Datei.
-- Wiederholbar (IF NOT EXISTS / ON DUPLICATE KEY UPDATE). Alles per Datenbank.
-- Hinweis: Migration 06 ist die Gotha-Erweiterung, deshalb hier 07.
SET NAMES utf8mb4;
SET time_zone = '+01:00';

-- Beitrittsweg je Job: 'fraktion' (Bewerbung/Einladung/Leitung/Admin),
-- 'jobcenter' (direkt annehmbar) oder 'none' (arbeitslos).
ALTER TABLE `rp_jobs`
    ADD COLUMN IF NOT EXISTS `join_type` VARCHAR(24) NOT NULL DEFAULT 'jobcenter' AFTER `whitelist`,
    ADD COLUMN IF NOT EXISTS `description` VARCHAR(512) NOT NULL DEFAULT '' AFTER `join_type`,
    ADD COLUMN IF NOT EXISTS `sort_order` INT UNSIGNED NOT NULL DEFAULT 100 AFTER `description`,
    ADD INDEX IF NOT EXISTS `idx_jobs_join_type` (`join_type`,`sort_order`,`name`);

-- Staatliche Fraktionen / Jobs mit Verantwortung: NICHT im Jobcenter.
-- Polizei, Rettungsdienst, Feuerwehr, Gericht, Makler (Hausfreigaben),
-- Presse (Stadtnachrichten). Beitritt nur ueber /fraktion.
UPDATE `rp_jobs` SET `join_type`='fraktion', `whitelist`=1, `sort_order`=10,
    `description`='Streife, Verkehrskontrollen, Festnahmen, Leitstelle 110, MDT und Bussgelder. Nur per Bewerbung/Einladung.'
    WHERE `name`='police';
UPDATE `rp_jobs` SET `join_type`='fraktion', `whitelist`=1, `sort_order`=20,
    `description`='Patienten versorgen, Krankentransporte, Leitstelle 112 im St. Georg Klinikum. Nur per Bewerbung/Einladung.'
    WHERE `name`='ambulance';
UPDATE `rp_jobs` SET `join_type`='fraktion', `whitelist`=1, `sort_order`=30,
    `description`='Braende loeschen, technische Hilfeleistung, Einsaetze ueber 112. Nur per Bewerbung/Einladung.'
    WHERE `name`='feuerwehr';
UPDATE `rp_jobs` SET `join_type`='fraktion', `whitelist`=1, `sort_order`=40,
    `description`='Verhandlungen fuehren, Urteile sprechen, Kaution festlegen. Nur per Bewerbung/Einladung.'
    WHERE `name`='richter';
UPDATE `rp_jobs` SET `join_type`='fraktion', `whitelist`=1, `sort_order`=50,
    `description`='Haeuser verkaufen und Kaufanfragen an beliebigen Wohnhaeusern freigeben oder ablehnen. Nur per Bewerbung/Einladung.'
    WHERE `name`='makler';
UPDATE `rp_jobs` SET `join_type`='fraktion', `whitelist`=1, `sort_order`=60,
    `description`='Stadtnachrichten recherchieren und veroeffentlichen. Nur per Bewerbung/Einladung.'
    WHERE `name`='presse';

-- Jobcenter-Jobs: direkt annehmbar, ohne Bewerbung.
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=110,
    `description`='Autos am Fliessband bauen: 7 Stationen von Teile holen bis Auslieferung, Schichtbonus.'
    WHERE `name`='opel';
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=120,
    `description`='Fahrzeuge reparieren, warten und Kundenfahrzeuge instand setzen.'
    WHERE `name`='mechanic';
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=130,
    `description`='Mülltonnen leeren und Touren durch Eisenach fahren.'
    WHERE `name`='muell';
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=140,
    `description`='Fahrgaeste sicher durch Eisenach und Gotha befoerdern.'
    WHERE `name`='taxi';
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=150,
    `description`='Buslinien fahren und Haltestellen in Eisenach/Gotha bedienen.'
    WHERE `name`='bus';
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=160,
    `description`='Pakete sortieren und an Kunden in der Stadt zustellen.'
    WHERE `name`='paket';
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=170,
    `description`='Ware an Firmen, Shops und Tankstellen ausliefern.'
    WHERE `name`='lieferant';
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=180,
    `description`='Kunden bedienen, Kasse fuehren, Regale und Tankstelle betreuen.'
    WHERE `name`='shop';
UPDATE `rp_jobs` SET `join_type`='none', `whitelist`=0, `sort_order`=999,
    `description`='Startstatus ohne Job. Jobcenter: /jobcenter, Fraktionen: /fraktion.'
    WHERE `name`='arbeitslos';

-- Bewerbungen an Fraktionen. Nur eine offene Bewerbung je Spieler+Fraktion
-- (generierte Spalte + Unique-Index, race-sicher).
CREATE TABLE IF NOT EXISTS `rp_faction_applications` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `job` VARCHAR(64) NOT NULL,
    `applicant_name` VARCHAR(128) NOT NULL DEFAULT '',
    `message` VARCHAR(1000) NOT NULL,
    `status` VARCHAR(24) NOT NULL DEFAULT 'offen' COMMENT 'offen/angenommen/abgelehnt/zurueckgezogen',
    `decided_by` VARCHAR(32) NULL,
    `decision_note` VARCHAR(255) NOT NULL DEFAULT '',
    `pending_key` VARCHAR(128) GENERATED ALWAYS AS
        (CASE WHEN `status`='offen' THEN CONCAT(`citizenid`,':',`job`) ELSE NULL END) STORED,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `decided_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_faction_app_pending` (`pending_key`),
    KEY `idx_faction_app_job_status` (`job`,`status`,`created_at`),
    KEY `idx_faction_app_citizen` (`citizenid`,`status`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Einladungen durch die Fraktionsleitung (Boss). Nur eine offene je Spieler+Fraktion.
CREATE TABLE IF NOT EXISTS `rp_faction_invites` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `job` VARCHAR(64) NOT NULL,
    `invited_by` VARCHAR(32) NOT NULL,
    `inviter_name` VARCHAR(128) NOT NULL DEFAULT '',
    `status` VARCHAR(24) NOT NULL DEFAULT 'offen' COMMENT 'offen/angenommen/abgelehnt/abgelaufen',
    `pending_key` VARCHAR(128) GENERATED ALWAYS AS
        (CASE WHEN `status`='offen' THEN CONCAT(`citizenid`,':',`job`) ELSE NULL END) STORED,
    `expires_at` TIMESTAMP NOT NULL DEFAULT (CURRENT_TIMESTAMP + INTERVAL 72 HOUR),
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `decided_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_faction_invite_pending` (`pending_key`),
    KEY `idx_faction_invite_citizen` (`citizenid`,`status`,`expires_at`),
    KEY `idx_faction_invite_job` (`job`,`status`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Verlauf: Bewerbung, Annahme, Ablehnung, Einladung, Beitritt, Austritt,
-- Entlassung, Admin-Setzung. Bleibt als Akte in der Datenbank.
CREATE TABLE IF NOT EXISTS `rp_faction_history` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `job` VARCHAR(64) NOT NULL,
    `action` VARCHAR(48) NOT NULL,
    `actor_citizenid` VARCHAR(32) NULL,
    `note` VARCHAR(512) NOT NULL DEFAULT '',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_faction_history_citizen` (`citizenid`,`created_at`),
    KEY `idx_faction_history_job` (`job`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO `rp_settings` (`setting_key`,`value`,`value_type`,`description`) VALUES
('fraktion_bewerbung_min_zeichen','20','number','Fraktion: Mindestlaenge Bewerbungstext'),
('fraktion_bewerbung_max_zeichen','1000','number','Fraktion: Maximallaenge Bewerbungstext'),
('fraktion_einladung_stunden','72','number','Fraktion: Einladung gueltig in Stunden'),
('fraktion_bewerbung_cooldown_minuten','5','number','Fraktion: Wartezeit zwischen Bewerbungen in Minuten')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),`value_type`=VALUES(`value_type`),`description`=VALUES(`description`);

INSERT INTO `rp_texts` (`text_key`,`title`,`body`) VALUES
('hilfe_fraktionen','Fraktionen','Staatliche Fraktionen (Polizei, Rettungsdienst, Feuerwehr, Gericht, Makler, Presse) gibt es NICHT im Jobcenter. Mit /fraktion bewerben oder Einladung annehmen. Die Leitung entscheidet ueber Bewerbungen.'),
('hilfe_jobcenter','Jobcenter','Normale Jobs direkt annehmen: /jobcenter (Opel-Werk, Werkstatt, Müllabfuhr, Taxi, Bus, Paketdienst, Lieferfahrer, Tankstelle & Shop). Kuendigen mit /kuendigen.'),
('hilfe_jobs','Jobs & Fraktionen','Jobcenter-Jobs: /jobcenter direkt annehmen. Fraktionen (Polizei/Rettung/Feuerwehr/Gericht/Makler/Presse): nur /fraktion mit Bewerbung/Einladung. Dienst /dienst, Aufgabe /arbeit, Opel /opel, Kuendigen /kuendigen.')
ON DUPLICATE KEY UPDATE `title`=VALUES(`title`),`body`=VALUES(`body`);

-- Jobcenter-Standort eindeutig benennen (Aussenstelle Gotha bleibt Jobcenter).
UPDATE `rp_locations` SET `name`='Jobcenter Eisenach'
    WHERE `loc_key` IN ('jobcenter','arbeitsagentur');
UPDATE `rp_locations` SET `name`='Jobcenter Gotha (Aussenstelle)'
    WHERE `loc_key`='gotha_arbeitsagentur';

DELETE FROM `rp_announcements` WHERE `sort_order` = 7;
INSERT INTO `rp_announcements` (`body`,`sort_order`) VALUES
('Jobs: Normale Arbeit im Jobcenter (/jobcenter). Polizei, Rettung, Feuerwehr, Gericht, Makler und Presse nur per Bewerbung ueber /fraktion!',7);

INSERT INTO `rp_migrations` (`version`) VALUES ('07_fraktionen_jobcenter')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);
