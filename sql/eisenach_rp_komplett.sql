-- ============================================================
-- Eisenach RP - KOMPLETTE Datenbank in EINER SQL-Datei (v11)
-- 100% Selfmade, alles per Datenbank, keine JSON-Spieldaten.
-- ============================================================
-- Installation:
--   1. MariaDB-Datenbank anlegen (z. B. eisenach_rp, utf8mb4)
--   2. NUR diese eine Datei importieren:
--        mysql -u BENUTZER -p eisenach_rp < sql/eisenach_rp_komplett.sql
--      oder per HeidiSQL / phpMyAdmin importieren.
--   3. txAdmin QBox-Recipe installieren, config/custom.cfg anpassen.
-- Diese Datei enthaelt alle Stufen 01-13 in der richtigen Reihenfolge
-- (154 Tabellen inkl. Seeds: Jobs, 120 Haeuser, 107 Items mit Bildern,
-- Orte, Aktivitaeten, Einstellungen, Registry).
-- Erneuter Import ist soweit moeglich idempotent
-- (CREATE TABLE IF NOT EXISTS, INSERT ... ON DUPLICATE KEY UPDATE /
-- INSERT IGNORE, ADD COLUMN/INDEX IF NOT EXISTS).
-- ============================================================
SET NAMES utf8mb4;
SET time_zone = '+01:00';
SET FOREIGN_KEY_CHECKS = 0;
SET UNIQUE_CHECKS = 0;


-- ============================================================
-- Stufe: 01_grund.sql
-- ============================================================


CREATE TABLE IF NOT EXISTS `rp_migrations` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `version` VARCHAR(64) NOT NULL,
    `applied_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_version` (`version`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_players` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `license` VARCHAR(128) NOT NULL,
    `steam` VARCHAR(64) NULL,
    `name` VARCHAR(128) NOT NULL DEFAULT '',
    `first_seen` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `last_seen` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    `playtime_minutes` INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_license` (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_characters` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `license` VARCHAR(128) NOT NULL,
    `firstname` VARCHAR(64) NOT NULL DEFAULT '',
    `lastname` VARCHAR(64) NOT NULL DEFAULT '',
    `birthdate` DATE NULL,
    `origin` VARCHAR(128) NOT NULL DEFAULT 'Eisenach',
    `phone` VARCHAR(24) NULL,
    `job` VARCHAR(64) NOT NULL DEFAULT 'arbeitslos',
    `job_grade` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `second_job` VARCHAR(64) NULL,
    `position` VARCHAR(255) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_citizenid` (`citizenid`), KEY `idx_license` (`license`), KEY `idx_phone` (`phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_accounts` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `iban` VARCHAR(34) NOT NULL,
    `balance` DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    `cash` DECIMAL(14,2) NOT NULL DEFAULT 500.00,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_citizenid` (`citizenid`), UNIQUE KEY `uq_iban` (`iban`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_transactions` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `type` VARCHAR(32) NOT NULL,
    `amount` DECIMAL(14,2) NOT NULL,
    `balance_after` DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    `reason` VARCHAR(255) NOT NULL DEFAULT '',
    `counterparty` VARCHAR(64) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_citizenid` (`citizenid`), KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_jobs` (
    `name` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `type` VARCHAR(32) NOT NULL DEFAULT 'civil',
    `whitelist` TINYINT(1) NOT NULL DEFAULT 0,
    `duty_x` FLOAT NOT NULL DEFAULT 0,
    `duty_y` FLOAT NOT NULL DEFAULT 0,
    `duty_z` FLOAT NOT NULL DEFAULT 0,
    PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_job_grades` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `job` VARCHAR(64) NOT NULL,
    `grade` TINYINT UNSIGNED NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `salary_hour` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `is_boss` TINYINT(1) NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_job_grade` (`job`,`grade`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_player_jobs` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `job` VARCHAR(64) NOT NULL,
    `grade` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `on_duty` TINYINT(1) NOT NULL DEFAULT 0,
    `duty_since` TIMESTAMP NULL,
    `total_minutes` INT UNSIGNED NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_citizen_job` (`citizenid`,`job`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_vehicles_catalog` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `model` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `category` VARCHAR(64) NOT NULL,
    `price` DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_model` (`model`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_player_vehicles` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `model` VARCHAR(64) NOT NULL,
    `plate` VARCHAR(16) NOT NULL,
    `garage` VARCHAR(64) NOT NULL DEFAULT 'bahnhof',
    `state` VARCHAR(32) NOT NULL DEFAULT 'garage',
    `fuel` FLOAT NOT NULL DEFAULT 80,
    `body_health` FLOAT NOT NULL DEFAULT 1000,
    `engine_health` FLOAT NOT NULL DEFAULT 1000,
    `tuev_until` DATE NULL,
    `impound_fee` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_plate` (`plate`), KEY `idx_citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_vehicle_keys` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `vehicle_id` INT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_veh_citizen` (`vehicle_id`,`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_houses` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `address` VARCHAR(191) NOT NULL,
    `district` VARCHAR(64) NOT NULL,
    `price` DECIMAL(14,2) NOT NULL,
    `rooms` TINYINT UNSIGNED NOT NULL DEFAULT 3,
    `garage` TINYINT(1) NOT NULL DEFAULT 0,
    `x` FLOAT NOT NULL,
    `y` FLOAT NOT NULL,
    `z` FLOAT NOT NULL,
    `owner_citizenid` VARCHAR(32) NULL,
    `monthly_costs` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `alarm` TINYINT(1) NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_address` (`address`), KEY `idx_owner_citizenid` (`owner_citizenid`), KEY `idx_district` (`district`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_house_keys` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `house_id` INT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_house_citizen` (`house_id`,`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_house_payments` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `house_id` INT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `amount` DECIMAL(12,2) NOT NULL,
    `type` VARCHAR(32) NOT NULL,
    `due_at` DATE NULL,
    `paid_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_house_id` (`house_id`), KEY `idx_citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_house_requests` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `x` FLOAT NOT NULL,
    `y` FLOAT NOT NULL,
    `z` FLOAT NOT NULL,
    `district` VARCHAR(64) NOT NULL DEFAULT 'Eisenach',
    `rooms` TINYINT UNSIGNED NOT NULL DEFAULT 3,
    `price_offer` DECIMAL(14,2) NOT NULL,
    `status` VARCHAR(32) NOT NULL DEFAULT 'offen',
    `decided_by` VARCHAR(64) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_companies` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `name` VARCHAR(128) NOT NULL,
    `type` VARCHAR(64) NOT NULL,
    `owner_citizenid` VARCHAR(32) NOT NULL,
    `balance` DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_name` (`name`), KEY `idx_owner_citizenid` (`owner_citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_company_members` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `company_id` INT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `role` VARCHAR(64) NOT NULL DEFAULT 'Mitarbeiter',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_company_citizen` (`company_id`,`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_company_stock` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `company_id` INT UNSIGNED NOT NULL,
    `item` VARCHAR(64) NOT NULL,
    `amount` INT NOT NULL DEFAULT 0,
    `sell_price` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_company_item` (`company_id`,`item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_inventory_extra` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `item` VARCHAR(64) NOT NULL,
    `amount` INT NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_citizen_item` (`citizenid`,`item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_admin_bans` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `license` VARCHAR(128) NOT NULL,
    `citizenid` VARCHAR(32) NULL,
    `reason` VARCHAR(255) NOT NULL,
    `banned_by` VARCHAR(128) NOT NULL,
    `expires_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_license` (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_admin_warns` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `reason` VARCHAR(255) NOT NULL,
    `warned_by` VARCHAR(128) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_admin_logs` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `admin` VARCHAR(128) NOT NULL,
    `action` VARCHAR(64) NOT NULL,
    `target` VARCHAR(128) NULL,
    `details` VARCHAR(512) NOT NULL DEFAULT '',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_reports` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `category` VARCHAR(64) NOT NULL DEFAULT 'Support',
    `message` VARCHAR(512) NOT NULL,
    `status` VARCHAR(32) NOT NULL DEFAULT 'offen',
    `assigned_to` VARCHAR(128) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_whitelist` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `license` VARCHAR(128) NOT NULL,
    `note` VARCHAR(255) NOT NULL DEFAULT '',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_license` (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_logs` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `category` VARCHAR(64) NOT NULL,
    `citizenid` VARCHAR(32) NULL,
    `message` VARCHAR(512) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_category` (`category`), KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_needs` (
    `citizenid` VARCHAR(32) NOT NULL,
    `hunger` TINYINT UNSIGNED NOT NULL DEFAULT 100,
    `thirst` TINYINT UNSIGNED NOT NULL DEFAULT 100,
    `stress` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_licenses` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `type` VARCHAR(64) NOT NULL,
    `points` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `issued_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `expires_at` DATE NULL,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_citizen_type` (`citizenid`,`type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_phone_contacts` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `contact_citizenid` VARCHAR(32) NOT NULL,
    `name` VARCHAR(128) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_contact` (`citizenid`,`contact_citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_phone_messages` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `from_citizenid` VARCHAR(32) NOT NULL,
    `to_citizenid` VARCHAR(32) NOT NULL,
    `message` VARCHAR(512) NOT NULL,
    `read_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_to_citizenid` (`to_citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_phone_calls` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `from_citizenid` VARCHAR(32) NOT NULL,
    `to_number` VARCHAR(24) NOT NULL,
    `to_citizenid` VARCHAR(32) NULL,
    `agency` VARCHAR(32) NULL,
    `status` VARCHAR(32) NOT NULL DEFAULT 'klingelt',
    `started_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `ended_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`), KEY `idx_status` (`status`), KEY `idx_agency` (`agency`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_outfits` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `name` VARCHAR(64) NOT NULL,
    `data` TEXT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_outfit` (`citizenid`,`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_skills` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `skill` VARCHAR(64) NOT NULL,
    `xp` INT UNSIGNED NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_skill` (`citizenid`,`skill`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_shop_items` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `shop` VARCHAR(64) NOT NULL,
    `item` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `price` DECIMAL(10,2) NOT NULL,
    `stock` INT NOT NULL DEFAULT 100,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_shop_item` (`shop`,`item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_dispatchers` (
    `agency` VARCHAR(32) NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `since` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`agency`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_dispatch_calls` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `agency` VARCHAR(32) NOT NULL,
    `caller_citizenid` VARCHAR(32) NULL,
    `description` VARCHAR(512) NOT NULL,
    `priority` TINYINT UNSIGNED NOT NULL DEFAULT 2,
    `x` FLOAT NOT NULL DEFAULT 0,
    `y` FLOAT NOT NULL DEFAULT 0,
    `z` FLOAT NOT NULL DEFAULT 0,
    `status` VARCHAR(32) NOT NULL DEFAULT 'offen',
    `assigned_citizenid` VARCHAR(32) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_agency` (`agency`), KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_dispatch_units` (
    `citizenid` VARCHAR(32) NOT NULL,
    `agency` VARCHAR(32) NOT NULL,
    `status` VARCHAR(32) NOT NULL DEFAULT 'frei',
    `call_id` INT UNSIGNED NULL,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_mdt_reports` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `author_citizenid` VARCHAR(32) NOT NULL,
    `subject_citizenid` VARCHAR(32) NULL,
    `title` VARCHAR(191) NOT NULL,
    `body` TEXT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_subject_citizenid` (`subject_citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_warrants` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `reason` VARCHAR(512) NOT NULL,
    `issued_by` VARCHAR(128) NOT NULL,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_citizenid` (`citizenid`), KEY `idx_active` (`active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_evidence` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `label` VARCHAR(191) NOT NULL,
    `description` VARCHAR(512) NOT NULL DEFAULT '',
    `secured_by` VARCHAR(32) NOT NULL,
    `case_id` INT UNSIGNED NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_case_id` (`case_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_court_cases` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `defendant_citizenid` VARCHAR(32) NOT NULL,
    `charge` VARCHAR(512) NOT NULL,
    `judge_citizenid` VARCHAR(32) NULL,
    `hearing_at` TIMESTAMP NULL,
    `verdict` VARCHAR(512) NULL,
    `status` VARCHAR(32) NOT NULL DEFAULT 'offen',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_jail` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `reason` VARCHAR(512) NOT NULL,
    `minutes` INT UNSIGNED NOT NULL,
    `bail` DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    `released_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_fines` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `amount` DECIMAL(10,2) NOT NULL,
    `reason` VARCHAR(255) NOT NULL,
    `issued_by` VARCHAR(32) NOT NULL,
    `paid_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_market_listings` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `seller_citizenid` VARCHAR(32) NOT NULL,
    `item` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `price` DECIMAL(12,2) NOT NULL,
    `status` VARCHAR(32) NOT NULL DEFAULT 'offen',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_classifieds` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `title` VARCHAR(191) NOT NULL,
    `body` VARCHAR(512) NOT NULL,
    `price` DECIMAL(12,2) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_news` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `author_citizenid` VARCHAR(32) NOT NULL,
    `title` VARCHAR(191) NOT NULL,
    `body` TEXT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_job_offers` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `company_id` INT UNSIGNED NULL,
    `title` VARCHAR(191) NOT NULL,
    `body` VARCHAR(512) NOT NULL,
    `salary` DECIMAL(10,2) NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_daily_tasks` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `task` VARCHAR(128) NOT NULL,
    `progress` INT UNSIGNED NOT NULL DEFAULT 0,
    `goal` INT UNSIGNED NOT NULL DEFAULT 1,
    `reward` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `task_date` DATE NOT NULL,
    `done_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_daily` (`citizenid`,`task`,`task_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_achievements` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `achievement` VARCHAR(128) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_achievement` (`citizenid`,`achievement`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_pets` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `type` VARCHAR(32) NOT NULL,
    `name` VARCHAR(64) NOT NULL,
    `hunger` TINYINT UNSIGNED NOT NULL DEFAULT 100,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_citizenid` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_crafting_recipes` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `result_item` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `ingredients` VARCHAR(512) NOT NULL,
    `duration_sec` INT UNSIGNED NOT NULL DEFAULT 30,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_result` (`result_item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_leases` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `business` VARCHAR(64) NOT NULL,
    `tenant_citizenid` VARCHAR(32) NOT NULL,
    `weekly_rent` DECIMAL(12,2) NOT NULL,
    `revenue_share` DECIMAL(5,2) NOT NULL DEFAULT 0.70,
    `started_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`id`), KEY `idx_business` (`business`), KEY `idx_active` (`active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_restaurant_orders` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `dish` VARCHAR(128) NOT NULL,
    `price` DECIMAL(10,2) NOT NULL,
    `status` VARCHAR(32) NOT NULL DEFAULT 'bestellt',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_tuev` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `plate` VARCHAR(16) NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `result` VARCHAR(32) NOT NULL,
    `valid_until` DATE NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_plate` (`plate`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


INSERT INTO `rp_migrations` (`version`) VALUES ('01_grund')
ON DUPLICATE KEY UPDATE `version` = VALUES(`version`);

-- ============================================================
-- Stufe: 02_seed.sql
-- ============================================================


INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('arbeitslos','Arbeitslos','civil',0,0,0,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('arbeitslos',0,'Arbeitslos',0.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('police','Polizei Eisenach','leo',1,441.0,-981.0,30.7) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('police',0,'Polizeianwärter',16.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('police',1,'Polizeimeister',21.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('police',2,'Polizeiobermeister',25.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('police',3,'Polizeihauptmeister',30.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('police',4,'Polizeidirektor',38.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('ambulance','Rettungsdienst St. Georg Klinikum','ems',1,295.0,-1446.0,29.9) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('ambulance',0,'Rettungssanitäter in Ausbildung',15.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('ambulance',1,'Rettungssanitäter',20.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('ambulance',2,'Notfallsanitäter',26.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('ambulance',3,'Leitender Notarzt',36.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('feuerwehr','Feuerwehr Eisenach','ems',1,1193.0,-1464.0,34.7) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('feuerwehr',0,'Feuerwehranwärter',15.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('feuerwehr',1,'Feuerwehrmann',20.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('feuerwehr',2,'Oberbrandmeister',26.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('feuerwehr',3,'Stadtbrandinspektor',34.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('opel','Opel-Werk Eisenach','civil',0,1100.0,-2000.0,30.0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('opel',0,'Produktionshelfer',16.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('opel',1,'Facharbeiter',21.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('opel',2,'Schichtleiter',27.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('opel',3,'Werksleiter',36.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('taxi','Taxi Eisenach','civil',0,-1042.0,-2736.0,13.8) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('taxi',0,'Taxifahrer',15.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('taxi',1,'Fahrer mit Ortskunde',19.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('taxi',2,'Fuhrparkleiter',26.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('bus','Stadtverkehr Eisenach','civil',0,462.0,-641.0,28.5) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('bus',0,'Busfahrer',17.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('bus',1,'Linienfahrer',21.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('bus',2,'Betriebsleiter',30.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('muell','Müllabfuhr Eisenach','civil',0,-321.0,-1545.0,27.0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('muell',0,'Müllwerker',16.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('muell',1,'Fahrer',20.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('muell',2,'Kolonnenführer',26.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('paket','Paketdienst Eisenach','civil',0,78.0,-1812.0,26.6) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('paket',0,'Paketbote',15.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('paket',1,'Zusteller',19.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('paket',2,'Depotleiter',27.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('mechanic','Werkstatt Eisenach','civil',0,-347.0,-133.0,39.0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('mechanic',0,'Azubi',14.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('mechanic',1,'Mechaniker',20.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('mechanic',2,'Meister',28.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('mechanic',3,'Werkstattleiter',34.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('lieferant','Lieferfahrer Eisenach','civil',0,1200.0,-3100.0,5.9) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('lieferant',0,'Lieferfahrer',15.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('lieferant',1,'Fernfahrer',21.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('lieferant',2,'Disponent',28.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('shop','Tankstelle & Shop Eisenach','civil',0,24.0,-1347.0,29.5) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('shop',0,'Verkäufer',14.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('shop',1,'Schichtleiter',19.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('shop',2,'Filialleiter',27.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('richter','Amtsgericht Eisenach','justiz',1,-552.0,-190.0,38.2) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('richter',0,'Richter',35.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('richter',1,'Direktor des Amtsgerichts',42.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('presse','Eisenach Presse','civil',1,-1082.0,-247.0,37.8) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('presse',0,'Reporter',18.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('presse',1,'Chefredakteur',30.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES ('makler','Immobilien Eisenach','civil',1,-716.0,261.0,83.1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('makler',0,'Makler',20.00,0) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES ('makler',1,'Immobilienleiter',32.00,1) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Marktstraße 1, Altstadt','Altstadt',420000.00,2,1,-500.0,-1000.0,30.0,504.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Bahnhofstraße 2, Altstadt','Altstadt',438000.00,3,0,-445.0,-1000.0,30.0,525.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Wartburgallee 3, Altstadt','Altstadt',456000.00,4,1,-390.0,-1000.0,30.0,547.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Karlstraße 4, Altstadt','Altstadt',474000.00,5,0,-335.0,-1000.0,30.0,568.8) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Goethestraße 5, Altstadt','Altstadt',492000.00,6,1,-500.0,-930.0,30.0,590.4) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Schillerstraße 6, Altstadt','Altstadt',510000.00,2,0,-445.0,-930.0,30.0,612.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Rennbahn 7, Altstadt','Altstadt',528000.00,3,1,-390.0,-930.0,30.0,633.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Mühlhäuser Straße 8, Altstadt','Altstadt',546000.00,4,0,-335.0,-930.0,30.0,655.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Marktstraße 1, Bahnhofsviertel','Bahnhofsviertel',260000.00,2,1,-200.0,-1400.0,30.0,312.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Bahnhofstraße 2, Bahnhofsviertel','Bahnhofsviertel',278000.00,3,0,-145.0,-1400.0,30.0,333.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Wartburgallee 3, Bahnhofsviertel','Bahnhofsviertel',296000.00,4,1,-90.0,-1400.0,30.0,355.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Karlstraße 4, Bahnhofsviertel','Bahnhofsviertel',314000.00,5,0,-35.0,-1400.0,30.0,376.8) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Goethestraße 5, Bahnhofsviertel','Bahnhofsviertel',332000.00,6,1,-200.0,-1330.0,30.0,398.4) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Schillerstraße 6, Bahnhofsviertel','Bahnhofsviertel',350000.00,2,0,-145.0,-1330.0,30.0,420.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Rennbahn 7, Bahnhofsviertel','Bahnhofsviertel',368000.00,3,1,-90.0,-1330.0,30.0,441.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Mühlhäuser Straße 8, Bahnhofsviertel','Bahnhofsviertel',386000.00,4,0,-35.0,-1330.0,30.0,463.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Marktstraße 1, Wartburgblick','Wartburgblick',520000.00,2,1,-900.0,300.0,30.0,624.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Bahnhofstraße 2, Wartburgblick','Wartburgblick',538000.00,3,0,-845.0,300.0,30.0,645.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Wartburgallee 3, Wartburgblick','Wartburgblick',556000.00,4,1,-790.0,300.0,30.0,667.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Karlstraße 4, Wartburgblick','Wartburgblick',574000.00,5,0,-735.0,300.0,30.0,688.8) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Goethestraße 5, Wartburgblick','Wartburgblick',592000.00,6,1,-900.0,370.0,30.0,710.4) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Schillerstraße 6, Wartburgblick','Wartburgblick',610000.00,2,0,-845.0,370.0,30.0,732.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Rennbahn 7, Wartburgblick','Wartburgblick',628000.00,3,1,-790.0,370.0,30.0,753.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Mühlhäuser Straße 8, Wartburgblick','Wartburgblick',646000.00,4,0,-735.0,370.0,30.0,775.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Marktstraße 1, Opel-Siedlung','Opel-Siedlung',240000.00,2,1,900.0,-1900.0,30.0,288.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Bahnhofstraße 2, Opel-Siedlung','Opel-Siedlung',258000.00,3,0,955.0,-1900.0,30.0,309.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Wartburgallee 3, Opel-Siedlung','Opel-Siedlung',276000.00,4,1,1010.0,-1900.0,30.0,331.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Karlstraße 4, Opel-Siedlung','Opel-Siedlung',294000.00,5,0,1065.0,-1900.0,30.0,352.8) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Goethestraße 5, Opel-Siedlung','Opel-Siedlung',312000.00,6,1,900.0,-1830.0,30.0,374.4) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Schillerstraße 6, Opel-Siedlung','Opel-Siedlung',330000.00,2,0,955.0,-1830.0,30.0,396.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Rennbahn 7, Opel-Siedlung','Opel-Siedlung',348000.00,3,1,1010.0,-1830.0,30.0,417.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Mühlhäuser Straße 8, Opel-Siedlung','Opel-Siedlung',366000.00,4,0,1065.0,-1830.0,30.0,439.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Marktstraße 1, Klinikumviertel','Klinikumviertel',300000.00,2,1,300.0,-1600.0,30.0,360.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Bahnhofstraße 2, Klinikumviertel','Klinikumviertel',318000.00,3,0,355.0,-1600.0,30.0,381.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Wartburgallee 3, Klinikumviertel','Klinikumviertel',336000.00,4,1,410.0,-1600.0,30.0,403.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Karlstraße 4, Klinikumviertel','Klinikumviertel',354000.00,5,0,465.0,-1600.0,30.0,424.8) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Goethestraße 5, Klinikumviertel','Klinikumviertel',372000.00,6,1,300.0,-1530.0,30.0,446.4) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Schillerstraße 6, Klinikumviertel','Klinikumviertel',390000.00,2,0,355.0,-1530.0,30.0,468.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Rennbahn 7, Klinikumviertel','Klinikumviertel',408000.00,3,1,410.0,-1530.0,30.0,489.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Mühlhäuser Straße 8, Klinikumviertel','Klinikumviertel',426000.00,4,0,465.0,-1530.0,30.0,511.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Marktstraße 1, Nordstadt','Nordstadt',280000.00,2,1,200.0,400.0,30.0,336.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Bahnhofstraße 2, Nordstadt','Nordstadt',298000.00,3,0,255.0,400.0,30.0,357.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Wartburgallee 3, Nordstadt','Nordstadt',316000.00,4,1,310.0,400.0,30.0,379.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Karlstraße 4, Nordstadt','Nordstadt',334000.00,5,0,365.0,400.0,30.0,400.8) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Goethestraße 5, Nordstadt','Nordstadt',352000.00,6,1,200.0,470.0,30.0,422.4) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Schillerstraße 6, Nordstadt','Nordstadt',370000.00,2,0,255.0,470.0,30.0,444.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Rennbahn 7, Nordstadt','Nordstadt',388000.00,3,1,310.0,470.0,30.0,465.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Mühlhäuser Straße 8, Nordstadt','Nordstadt',406000.00,4,0,365.0,470.0,30.0,487.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Marktstraße 1, Südstadt','Südstadt',230000.00,2,1,-300.0,-1900.0,30.0,276.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Bahnhofstraße 2, Südstadt','Südstadt',248000.00,3,0,-245.0,-1900.0,30.0,297.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Wartburgallee 3, Südstadt','Südstadt',266000.00,4,1,-190.0,-1900.0,30.0,319.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Karlstraße 4, Südstadt','Südstadt',284000.00,5,0,-135.0,-1900.0,30.0,340.8) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Goethestraße 5, Südstadt','Südstadt',302000.00,6,1,-300.0,-1830.0,30.0,362.4) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Schillerstraße 6, Südstadt','Südstadt',320000.00,2,0,-245.0,-1830.0,30.0,384.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Rennbahn 7, Südstadt','Südstadt',338000.00,3,1,-190.0,-1830.0,30.0,405.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Mühlhäuser Straße 8, Südstadt','Südstadt',356000.00,4,0,-135.0,-1830.0,30.0,427.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Marktstraße 1, Villenviertel','Villenviertel',650000.00,2,1,-1400.0,600.0,30.0,780.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Bahnhofstraße 2, Villenviertel','Villenviertel',668000.00,3,0,-1345.0,600.0,30.0,801.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Wartburgallee 3, Villenviertel','Villenviertel',686000.00,4,1,-1290.0,600.0,30.0,823.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Karlstraße 4, Villenviertel','Villenviertel',704000.00,5,0,-1235.0,600.0,30.0,844.8) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Goethestraße 5, Villenviertel','Villenviertel',722000.00,6,1,-1400.0,670.0,30.0,866.4) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Schillerstraße 6, Villenviertel','Villenviertel',740000.00,2,0,-1345.0,670.0,30.0,888.0) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Rennbahn 7, Villenviertel','Villenviertel',758000.00,3,1,-1290.0,670.0,30.0,909.6) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_houses` (`address`,`district`,`price`,`rooms`,`garage`,`x`,`y`,`z`,`monthly_costs`) VALUES ('Mühlhäuser Straße 8, Villenviertel','Villenviertel',776000.00,4,0,-1235.0,670.0,30.0,931.2) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('panto','Kleinwagen Panto','Kleinwagen',5900.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('blista','Blista Kompakt','Kleinwagen',8900.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('issi2','Issi Stadtflitzer','Kleinwagen',7500.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('asea','Asea Limousine','Limousine',12400.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('premier','Premier Limousine','Limousine',15800.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('oracle','Oracle Business','Limousine',28900.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('schafter2','Schafter Premium','Limousine',34500.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('rebel','Rebel Pickup','Pickup',18900.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('bison','Bison Transporter','Transporter',21500.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('rumpo','Rumpo Kastenwagen','Transporter',16900.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('baller','Baller SUV','SUV',32400.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('granger','Granger Familien-SUV','SUV',27800.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('faggio','Faggio Roller','Motorrad',2900.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('bati','Bati Sportmotorrad','Motorrad',14500.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_vehicles_catalog` (`model`,`label`,`category`,`price`) VALUES ('sanchez','Sanchez Enduro','Motorrad',9800.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('kiosk','wasser','Wasser 0,5 l',1.20) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('kiosk','broetchen','Brötchen',0.80) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('kiosk','kaffee','Kaffee',2.50) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('supermarkt','wasser','Wasser 1,5 l',0.90) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('supermarkt','brot','Brot',2.20) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('supermarkt','apfel','Apfel',0.60) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('supermarkt','fertiggericht','Fertiggericht',4.50) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('tankstelle','wasser','Wasser 0,5 l',1.50) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('tankstelle','schokoriegel','Schokoriegel',1.30) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('tankstelle','kaffee','Kaffee',2.80) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('weihnachtsmarkt','gluehwein','Glühwein',4.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('weihnachtsmarkt','bratwurst','Bratwurst',5.00) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_shop_items` (`shop`,`item`,`label`,`price`) VALUES ('weihnachtsmarkt','gebrannte_mandeln','Gebrannte Mandeln',3.50) ON DUPLICATE KEY UPDATE `price`=VALUES(`price`);

INSERT INTO `rp_crafting_recipes` (`result_item`,`label`,`ingredients`,`duration_sec`) VALUES ('reparaturkit','Reparatur-Kit','werkzeug:1,metall:2',60) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`);

INSERT INTO `rp_crafting_recipes` (`result_item`,`label`,`ingredients`,`duration_sec`) VALUES ('moebel_stuhl','Holzstuhl','holz:3',45) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`);

INSERT INTO `rp_crafting_recipes` (`result_item`,`label`,`ingredients`,`duration_sec`) VALUES ('moebel_tisch','Holztisch','holz:6',90) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`);

INSERT INTO `rp_crafting_recipes` (`result_item`,`label`,`ingredients`,`duration_sec`) VALUES ('verbandskasten','Verbandskasten','verband:2,alkohol:1',30) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`);

INSERT INTO `rp_crafting_recipes` (`result_item`,`label`,`ingredients`,`duration_sec`) VALUES ('bratwurst_teller','Bratwurst-Teller','wurst:1,brotchen:1',25) ON DUPLICATE KEY UPDATE `label`=VALUES(`label`);


INSERT INTO `rp_migrations` (`version`) VALUES ('02_seed') ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);

-- ============================================================
-- Stufe: 03_vertiefung.sql
-- ============================================================


-- ---------------------------------------------------------------------------
-- Haeuser: Lager, Kleiderschrank, Moebel
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rp_house_storage` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `house_id` INT UNSIGNED NOT NULL,
    `item` VARCHAR(64) NOT NULL,
    `amount` INT UNSIGNED NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_house_item` (`house_id`,`item`),
    KEY `idx_house_storage_house` (`house_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_house_wardrobe` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `house_id` INT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `outfit_name` VARCHAR(64) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_house_wardrobe` (`house_id`,`citizenid`,`outfit_name`),
    KEY `idx_house_wardrobe_house` (`house_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_furniture_catalog` (
    `id` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `model` VARCHAR(128) NOT NULL,
    `price` DECIMAL(12,2) NOT NULL,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_house_furniture` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `house_id` INT UNSIGNED NOT NULL,
    `furniture_id` VARCHAR(64) NOT NULL,
    `slot` INT UNSIGNED NOT NULL,
    `bought_by` VARCHAR(32) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_house_furniture_slot` (`house_id`,`slot`),
    KEY `idx_house_furniture_house` (`house_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


INSERT INTO `rp_furniture_catalog` (`id`,`label`,`model`,`price`) VALUES
    ('stuhl','Holzstuhl','prop_chair_01a',180.00),
    ('tisch','Esstisch','prop_table_03',650.00),
    ('sofa','Sofa','prop_couch_01',1450.00),
    ('fernseher','Fernseher','prop_tv_flat_01',990.00),
    ('bett','Bett','prop_bed_01',1200.00),
    ('pflanze','Zimmerpflanze','prop_plant_interior_05a',120.00),
    ('regal','Regal','prop_shelf_01a',520.00),
    ('lampe','Stehlampe','prop_floor_lamp_01',240.00)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`), `model`=VALUES(`model`), `price`=VALUES(`price`), `active`=1;


-- ---------------------------------------------------------------------------
-- Firmen-Lieferketten: Grosshandel, Bestellungen, Firmenbuchungen
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rp_supply_catalog` (
    `item` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `wholesale_price` DECIMAL(12,2) NOT NULL,
    `recommended_price` DECIMAL(12,2) NOT NULL,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`item`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_company_supply_orders` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `company_id` INT UNSIGNED NOT NULL,
    `item` VARCHAR(64) NOT NULL,
    `amount` INT UNSIGNED NOT NULL,
    `unit_price` DECIMAL(12,2) NOT NULL,
    `total_price` DECIMAL(14,2) NOT NULL,
    `status` VARCHAR(32) NOT NULL DEFAULT 'bestellt',
    `ordered_by` VARCHAR(32) NOT NULL,
    `delivered_by` VARCHAR(32) NULL,
    `eta_at` TIMESTAMP NOT NULL,
    `delivered_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_supply_company_status` (`company_id`,`status`),
    KEY `idx_supply_eta` (`status`,`eta_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_company_transactions` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `company_id` INT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(32) NULL,
    `type` VARCHAR(48) NOT NULL,
    `amount` DECIMAL(14,2) NOT NULL,
    `balance_after` DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    `reason` VARCHAR(255) NOT NULL DEFAULT '',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_company_tx_company_created` (`company_id`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


INSERT INTO `rp_supply_catalog` (`item`,`label`,`wholesale_price`,`recommended_price`) VALUES
    ('wasser','Wasser 0,5 l',0.55,1.20),
    ('broetchen','Brötchen',0.35,0.80),
    ('kaffee','Kaffee',1.10,2.50),
    ('brot','Brot',1.00,2.20),
    ('fertiggericht','Fertiggericht',2.20,4.50),
    ('schokoriegel','Schokoriegel',0.60,1.30),
    ('holz','Holz',4.00,8.00),
    ('metall','Metall',6.00,12.00),
    ('werkzeug','Werkzeug',18.00,35.00),
    ('verband','Verbandmaterial',3.00,7.00)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),
    `wholesale_price`=VALUES(`wholesale_price`),
    `recommended_price`=VALUES(`recommended_price`), `active`=1;


-- ---------------------------------------------------------------------------
-- Admin/Support und Sicherheit
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rp_admin_notes` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `author` VARCHAR(128) NOT NULL,
    `note` VARCHAR(512) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_admin_notes_citizen_created` (`citizenid`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_security_events` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NULL,
    `source` INT UNSIGNED NULL,
    `event` VARCHAR(96) NOT NULL,
    `details` VARCHAR(512) NOT NULL DEFAULT '',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_security_event_created` (`event`,`created_at`),
    KEY `idx_security_citizen_created` (`citizenid`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


ALTER TABLE `rp_reports`
    ADD COLUMN IF NOT EXISTS `priority` VARCHAR(24) NOT NULL DEFAULT 'normal' AFTER `category`,
    ADD COLUMN IF NOT EXISTS `assigned_citizenid` VARCHAR(32) NULL AFTER `assigned_to`,
    ADD COLUMN IF NOT EXISTS `closed_at` TIMESTAMP NULL AFTER `assigned_citizenid`;


-- ---------------------------------------------------------------------------
-- Tagesaufgaben und Erfolge
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `rp_daily_task_defs` (
    `task_key` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `goal` INT UNSIGNED NOT NULL DEFAULT 1,
    `reward` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    `achievement` VARCHAR(128) NULL,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`task_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


INSERT INTO `rp_daily_task_defs` (`task_key`,`label`,`goal`,`reward`,`achievement`) VALUES
    ('arbeit','3 Arbeitsaufgaben erledigen',3,100.00,'Fleissiger Arbeiter'),
    ('lieferung','2 Firmenlieferungen abschliessen',2,120.00,'Zuverlaessiger Lieferant'),
    ('verkauf','2 Marktplatz-Verkaeufe abschliessen',2,80.00,'Haendler von Eisenach'),
    ('haus','Zuhause besuchen und Lager nutzen',2,60.00,'Zuhause in Eisenach'),
    ('stadt','Eisenach erkunden (5 Orte)',5,60.00,'Stadtkenner'),
    ('hilfe','Einem Spieler helfen',1,50.00,'Hilfsbereit')
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`), `goal`=VALUES(`goal`),
    `reward`=VALUES(`reward`), `achievement`=VALUES(`achievement`), `active`=1;


ALTER TABLE `rp_daily_tasks`
    ADD COLUMN IF NOT EXISTS `task_key` VARCHAR(64) NULL AFTER `citizenid`,
    ADD COLUMN IF NOT EXISTS `claimed_at` TIMESTAMP NULL AFTER `done_at`;

ALTER TABLE `rp_achievements`
    ADD COLUMN IF NOT EXISTS `points` INT UNSIGNED NOT NULL DEFAULT 10 AFTER `achievement`;

ALTER TABLE `rp_characters`
    ADD COLUMN IF NOT EXISTS `current_outfit` VARCHAR(64) NULL;

ALTER TABLE `rp_houses`
    ADD COLUMN IF NOT EXISTS `interior_style` VARCHAR(64) NOT NULL DEFAULT 'standard';

ALTER TABLE `rp_company_stock`
    ADD COLUMN IF NOT EXISTS `reorder_level` INT UNSIGNED NOT NULL DEFAULT 5 AFTER `sell_price`;


-- Nur ein aktiver Pachtvertrag pro Betrieb. Inaktive Altvertraege bleiben
-- durch den NULL-Wert der generierten Spalte mehrfach erlaubt.
ALTER TABLE `rp_leases`
    ADD COLUMN IF NOT EXISTS `active_business` VARCHAR(64)
        GENERATED ALWAYS AS (IF(`active` = 1, `business`, NULL)) STORED;

ALTER TABLE `rp_leases`
    ADD UNIQUE INDEX IF NOT EXISTS `uq_active_lease_business` (`active_business`);


-- ---------------------------------------------------------------------------
-- Indizes fuer haeufige Abfragen
-- ---------------------------------------------------------------------------
ALTER TABLE `rp_transactions`
    ADD INDEX IF NOT EXISTS `idx_tx_citizen_created` (`citizenid`,`created_at`);

ALTER TABLE `rp_reports`
    ADD INDEX IF NOT EXISTS `idx_reports_status_priority_created` (`status`,`priority`,`created_at`);

ALTER TABLE `rp_market_listings`
    ADD INDEX IF NOT EXISTS `idx_market_status_created` (`status`,`created_at`);

ALTER TABLE `rp_phone_calls`
    ADD INDEX IF NOT EXISTS `idx_phone_calls_status_agency` (`status`,`agency`),
    ADD INDEX IF NOT EXISTS `idx_phone_calls_from_created` (`from_citizenid`,`started_at`),
    ADD INDEX IF NOT EXISTS `idx_phone_calls_to_created` (`to_citizenid`,`started_at`);

ALTER TABLE `rp_dispatch_calls`
    ADD INDEX IF NOT EXISTS `idx_dispatch_agency_status_priority` (`agency`,`status`,`priority`,`created_at`);

ALTER TABLE `rp_daily_tasks`
    ADD INDEX IF NOT EXISTS `idx_daily_citizen_date` (`citizenid`,`task_date`),
    ADD UNIQUE INDEX IF NOT EXISTS `uq_daily_task_key` (`citizenid`,`task_key`,`task_date`);

ALTER TABLE `rp_logs`
    ADD INDEX IF NOT EXISTS `idx_logs_category_created` (`category`,`created_at`);

ALTER TABLE `rp_house_payments`
    ADD INDEX IF NOT EXISTS `idx_house_payments_open` (`citizenid`,`paid_at`,`due_at`);

ALTER TABLE `rp_company_members`
    ADD INDEX IF NOT EXISTS `idx_company_members_citizen` (`citizenid`);


INSERT INTO `rp_migrations` (`version`) VALUES ('03_vertiefung')
ON DUPLICATE KEY UPDATE `version` = VALUES(`version`);

-- ============================================================
-- Stufe: 04_items_datenbank.sql
-- ============================================================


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
    `image` VARCHAR(255) NOT NULL COMMENT 'Bildpfad in items',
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
ALTER TABLE `rp_announcements` ADD UNIQUE INDEX IF NOT EXISTS `uq_ann_body` (`body`);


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

INSERT IGNORE INTO `rp_announcements` (`body`,`sort_order`) VALUES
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

INSERT IGNORE INTO `rp_restaurant_menu` (`name`,`price`,`sort_order`) VALUES ('Thüringer Bratwurst',9.50,1),('Klöße mit Roulade',16.90,2),('Kartoffelsuppe',7.50,3),('Kaffee und Kuchen',6.50,4);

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

-- ============================================================
-- Stufe: 05_opel_produktion.sql
-- ============================================================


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

INSERT IGNORE INTO `rp_announcements` (`body`,`sort_order`) VALUES
('Opel-Werk Eisenach sucht Produktionshelfer: Produktionskette mit /opel, Schichtbonus inklusive!',6);


INSERT INTO `rp_migrations` (`version`) VALUES ('05_opel_produktion')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);

-- ============================================================
-- Stufe: 06_gotha.sql
-- ============================================================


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


-- Neue Items nur mit Bild (SVG in items/html/images/).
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

INSERT IGNORE INTO `rp_announcements` (`body`,`sort_order`) VALUES
('Neu: Gotha ist die zweite Stadt! /gotha zeigt alle Orte, Bus ab Eisenach Bahnhof mit /verbindung.',7),
('Haeuser in Gotha sind kaufbar: /haeuserliste gotha. Notruf aus Gotha geht an Polizeiinspektion/Helios Klinikum Gotha.',8);


INSERT INTO `rp_migrations` (`version`) VALUES ('06_gotha')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);

-- ============================================================
-- Stufe: 07_fraktionen_jobcenter.sql
-- ============================================================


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

INSERT IGNORE INTO `rp_announcements` (`body`,`sort_order`) VALUES
('Jobs: Normale Arbeit im Jobcenter (/jobcenter). Polizei, Rettung, Feuerwehr, Gericht, Makler und Presse nur per Bewerbung ueber /fraktion!',7);


INSERT INTO `rp_migrations` (`version`) VALUES ('07_fraktionen_jobcenter')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);

-- ============================================================
-- Stufe: 08_design_tasten.sql
-- ============================================================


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

-- ============================================================
-- Stufe: 09_bezahlen_schulden_schufa.sql
-- ============================================================


CREATE TABLE IF NOT EXISTS rp_payment_methods (
  method_key VARCHAR(32) PRIMARY KEY, label VARCHAR(80) NOT NULL, description VARCHAR(255) NOT NULL DEFAULT '',
  fee_percent DECIMAL(5,2) NOT NULL DEFAULT 0, min_amount DECIMAL(12,2) NOT NULL DEFAULT 0.01,
  max_amount DECIMAL(12,2) NOT NULL DEFAULT 100000, requires_account TINYINT(1) NOT NULL DEFAULT 0,
  requires_pin_above DECIMAL(12,2) NULL, active TINYINT(1) NOT NULL DEFAULT 1, sort_order INT NOT NULL DEFAULT 0
) ENGINE=InnoDB;

INSERT INTO rp_payment_methods (method_key,label,description,fee_percent,max_amount,requires_account,requires_pin_above,sort_order) VALUES
 ('bargeld','Bargeld','Barzahlung aus der Geldboerse',0,5000,0,NULL,1),
 ('ec','EC-Karte / Girocard','Sparkassen-EC-Karte, kontaktlos bis Limit, darueber PIN',0,2000,1,50,2),
 ('visa','Kreditkarte Visa','Ingame-Kreditkarte mit Monatsabrechnung',0,5000,1,NULL,3),
 ('mastercard','Kreditkarte Mastercard','Ingame-Kreditkarte mit Monatsabrechnung',0,5000,1,NULL,4),
 ('paypal','PayPal','Ingame-PayPal-Konto, Aufladung vom Girokonto',0,5000,1,NULL,5),
 ('klarna_rechnung','Klarna Rechnung','Jetzt kaufen, in 30 Tagen zahlen (Bonitaet noetig)',0,2000,1,NULL,6),
 ('klarna_raten','Klarna Ratenkauf','Raten mit Zinsen, Bonitaet noetig',0,5000,1,NULL,7),
 ('sepa','SEPA-Ueberweisung','Direkt vom Sparkassen-Girokonto',0,100000,0,NULL,8),
 ('nfc','Handy-Bezahlen (NFC)','Mit Handy am Terminal, Bestaetigung im Handy',0,500,1,50,9),
 ('gutschein','Gutschein','Gutschein-Guthaben einloesen',0,1000,1,NULL,10)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),fee_percent=VALUES(fee_percent),max_amount=VALUES(max_amount),requires_account=VALUES(requires_account),requires_pin_above=VALUES(requires_pin_above),sort_order=VALUES(sort_order);


CREATE TABLE IF NOT EXISTS rp_player_payment_accounts (
  citizenid VARCHAR(32) NOT NULL, provider VARCHAR(32) NOT NULL,
  account_name VARCHAR(120) NOT NULL DEFAULT '', balance DECIMAL(12,2) NOT NULL DEFAULT 0,
  credit_limit DECIMAL(12,2) NOT NULL DEFAULT 0, status ENUM('aktiv','gesperrt','gekuendigt') NOT NULL DEFAULT 'aktiv',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (citizenid, provider), INDEX idx_payacc_provider (provider)
) ENGINE=InnoDB;


CREATE TABLE IF NOT EXISTS rp_ec_cards (
  citizenid VARCHAR(32) PRIMARY KEY, card_number VARCHAR(32) NOT NULL UNIQUE,
  pin_hash VARCHAR(128) NOT NULL, status ENUM('aktiv','gesperrt') NOT NULL DEFAULT 'aktiv',
  contactless_limit DECIMAL(12,2) NOT NULL DEFAULT 50, daily_limit DECIMAL(12,2) NOT NULL DEFAULT 1000,
  spent_today DECIMAL(12,2) NOT NULL DEFAULT 0, spent_date DATE NULL,
  pin_failures INT NOT NULL DEFAULT 0, issued_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, expires_at DATE NULL
) ENGINE=InnoDB;


CREATE TABLE IF NOT EXISTS rp_payment_transactions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(32) NOT NULL,
  method_key VARCHAR(32) NOT NULL, amount DECIMAL(12,2) NOT NULL, fee DECIMAL(12,2) NOT NULL DEFAULT 0,
  purpose VARCHAR(255) NOT NULL DEFAULT '', status ENUM('ok','abgelehnt','rueckbuchung') NOT NULL DEFAULT 'ok',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, INDEX idx_paytx_citizen (citizenid, created_at)
) ENGINE=InnoDB;


CREATE TABLE IF NOT EXISTS rp_credit_scores (
  citizenid VARCHAR(32) PRIMARY KEY, score INT NOT NULL DEFAULT 750,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;


CREATE TABLE IF NOT EXISTS rp_schufa_entries (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(32) NOT NULL,
  kind VARCHAR(48) NOT NULL, delta INT NOT NULL DEFAULT 0, score_after INT NOT NULL,
  note VARCHAR(255) NOT NULL DEFAULT '', created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_schufa_citizen (citizenid, created_at)
) ENGINE=InnoDB;


CREATE TABLE IF NOT EXISTS rp_debts (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(32) NOT NULL,
  kind ENUM('sparkasse_kredit','klarna_rechnung','klarna_raten','handyvertrag','hausfinanzierung','bussgeld','inkasso') NOT NULL,
  label VARCHAR(160) NOT NULL, principal DECIMAL(12,2) NOT NULL, interest_percent DECIMAL(5,2) NOT NULL DEFAULT 0,
  total_amount DECIMAL(12,2) NOT NULL, remaining DECIMAL(12,2) NOT NULL,
  monthly_rate DECIMAL(12,2) NOT NULL, months INT NOT NULL DEFAULT 12, paid_months INT NOT NULL DEFAULT 0,
  reminder_level INT NOT NULL DEFAULT 0,
  status ENUM('aktiv','mahnung','inkasso','gepfaendet','abbezahlt') NOT NULL DEFAULT 'aktiv',
  next_due_at TIMESTAMP NULL, created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_debts_citizen (citizenid, status), INDEX idx_debts_due (status, next_due_at)
) ENGINE=InnoDB;


CREATE TABLE IF NOT EXISTS rp_debt_installments (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, debt_id BIGINT UNSIGNED NOT NULL, citizenid VARCHAR(32) NOT NULL,
  amount DECIMAL(12,2) NOT NULL, fee DECIMAL(12,2) NOT NULL DEFAULT 0,
  status ENUM('offen','bezahlt','verspaetet','inkasso') NOT NULL DEFAULT 'offen',
  due_at TIMESTAMP NULL, paid_at TIMESTAMP NULL, created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_install_debt (debt_id), INDEX idx_install_citizen (citizenid, status)
) ENGINE=InnoDB;


INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
 ('ec_card_fee','10','number','Gebuehr EC-Karte beantragen/Ersatz in Euro'),
 ('ec_contactless_limit','50','number','Kontaktlos-Limit EC-Karte ohne PIN'),
 ('ec_daily_limit','1000','number','Tageslimit EC-Karte'),
 ('schufa_start_score','750','number','Start-Schufa-Score neuer Charaktere (0-1000)'),
 ('schufa_min_klarna','600','number','Mindest-Score fuer Klarna'),
 ('schufa_min_kredit','650','number','Mindest-Score fuer Sparkassen-Kredit'),
 ('schufa_min_handyvertrag','550','number','Mindest-Score fuer Handyvertrag (darunter nur Prepaid)'),
 ('schufa_min_hausfinanzierung','700','number','Mindest-Score fuer Hausfinanzierung'),
 ('kredit_max_betrag','50000','number','Maximaler Sparkassen-Kredit'),
 ('kredit_basis_zins','6.9','number','Basiszins Kredit Prozent, je nach Schufa angepasst'),
 ('klarna_raten_zins','11.9','number','Zins Klarna Ratenkauf Prozent'),
 ('mahngebuehr_1','5','number','Mahngebuehr Stufe 1'),
 ('mahngebuehr_2','15','number','Mahngebuehr Stufe 2'),
 ('mahngebuehr_3','35','number','Mahngebuehr Stufe 3 / Inkasso'),
 ('pfaendungsgrenze','1500','number','Pfändungsgrenze: so viel bleibt auf dem Konto'),
 ('schulden_abbuchung_tage','30','number','Abstand der Schulden-Raten in Tagen')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),`value_type`=VALUES(`value_type`),description=VALUES(description);


INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
 ('ec_karte','EC-Karte','Sparkassen-EC-Karte / Girocard. PIN niemals weitergeben!','Dokumente',10,10,0,'images/ec_karte.svg',0,1),
 ('kreditkarte_visa','Kreditkarte Visa','Ingame-Kreditkarte Visa mit Monatsabrechnung.','Dokumente',10,0,0,'images/kreditkarte_visa.svg',0,1),
 ('kreditkarte_mastercard','Kreditkarte Mastercard','Ingame-Kreditkarte Mastercard mit Monatsabrechnung.','Dokumente',10,0,0,'images/kreditkarte_mastercard.svg',0,1),
 ('gutschein','Gutschein','Gutschein zum Einloesen in Shops.','Sonstiges',10,25,0,'images/gutschein.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),image=VALUES(image),active=1;


INSERT INTO rp_texts (text_key, title, body) VALUES
 ('hilfe_bezahlen','Bezahlen: EC, PayPal, Klarna & Co.','Alles Ingame, kein echtes Geld. EC-Karte bei der Sparkasse: /eckarte beantragen PIN (4 Ziffern), /eckarte sperren|entsperren|ersatz. Ingame-Konten: /paypal eroeffnen NAME, /paypal aufladen BETRAG, /klarna eroeffnen. Im Shop Bezahlmethode waehlen: Bargeld, EC (ueber 50 Euro mit PIN), Visa/Mastercard, PayPal, Klarna Rechnung/Raten, SEPA, Handy-NFC, Gutschein. Kontoauszug: /kontoauszug.'),
 ('hilfe_schulden','Schulden & Schufa','Dein Schufa-Score (0-1000) steht in /charakter und /bankmenu, Verlauf mit /schufa. Kredit bei der Sparkasse: /kredit BETRAG MONATE (Warnung mit Gesamtkosten). Schulden/Raten: /schulden, Rate zahlen: /schulden zahlen ID. Schlechter Score = kein Klarna/Kredit/Handyvertrag/Hausfinanzierung oder hoehere Zinsen. Mahnungen Stufe 1-3, dann Inkasso und Pfaendung bis zur Pfaendungsgrenze. Pünktliche Raten verbessern den Score langsam.')
ON DUPLICATE KEY UPDATE title=VALUES(title), body=VALUES(body);


INSERT INTO rp_migrations (`version`) VALUES ('09_bezahlen_schulden_schufa')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);

-- ============================================================
-- Stufe: 10_aktivitaeten_crime_zeugen.sql
-- ============================================================


CREATE TABLE IF NOT EXISTS `rp_activities` (
    `activity_key` VARCHAR(64) NOT NULL,
    `label` VARCHAR(128) NOT NULL,
    `category` VARCHAR(24) NOT NULL COMMENT 'crime/neutral',
    `description` VARCHAR(512) NOT NULL DEFAULT '',
    `loc_key` VARCHAR(64) NOT NULL,
    `finish_loc_key` VARCHAR(64) NOT NULL DEFAULT '',
    `city_key` VARCHAR(64) NOT NULL DEFAULT 'eisenach',
    `radius_m` INT UNSIGNED NOT NULL DEFAULT 35,
    `min_police` INT UNSIGNED NOT NULL DEFAULT 0,
    `min_team` INT UNSIGNED NOT NULL DEFAULT 1,
    `max_team` INT UNSIGNED NOT NULL DEFAULT 4,
    `duration_sec` INT UNSIGNED NOT NULL DEFAULT 60,
    `gather_sec` INT UNSIGNED NOT NULL DEFAULT 120,
    `global_cooldown_sec` INT UNSIGNED NOT NULL DEFAULT 900,
    `player_cooldown_sec` INT UNSIGNED NOT NULL DEFAULT 1800,
    `reward_min` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `reward_max` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `reward_item` VARCHAR(64) NOT NULL DEFAULT '',
    `item_min` INT UNSIGNED NOT NULL DEFAULT 0,
    `item_max` INT UNSIGNED NOT NULL DEFAULT 0,
    `required_item` VARCHAR(64) NOT NULL DEFAULT '',
    `required_amount` INT UNSIGNED NOT NULL DEFAULT 0,
    `consume_required` TINYINT(1) NOT NULL DEFAULT 0,
    `entry_fee` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `success_chance` INT UNSIGNED NOT NULL DEFAULT 100 COMMENT 'Prozent',
    `alarm` TINYINT(1) NOT NULL DEFAULT 0,
    `witness_chance` INT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Prozent, 0 = Einstellung',
    `wanted_level` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `fine_min` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `fine_max` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `jail_min` INT UNSIGNED NOT NULL DEFAULT 0,
    `jail_max` INT UNSIGNED NOT NULL DEFAULT 0,
    `schufa_delta` INT NOT NULL DEFAULT 0,
    `skill` VARCHAR(64) NOT NULL DEFAULT '',
    `xp` INT UNSIGNED NOT NULL DEFAULT 0,
    `minigame` VARCHAR(32) NOT NULL DEFAULT '' COMMENT 'tresor/vitrine/schloss',
    `sort_order` INT UNSIGNED NOT NULL DEFAULT 100,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`activity_key`),
    KEY `idx_activities_cat` (`category`,`active`,`sort_order`),
    KEY `idx_activities_loc` (`loc_key`,`active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_activity_sessions` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `activity_key` VARCHAR(64) NOT NULL,
    `leader_citizenid` VARCHAR(32) NOT NULL,
    `status` VARCHAR(24) NOT NULL DEFAULT 'sammeln' COMMENT 'sammeln/aktiv/abgeschlossen/abgebrochen/fehlgeschlagen',
    `city_key` VARCHAR(64) NOT NULL DEFAULT 'eisenach',
    `x` DOUBLE NOT NULL DEFAULT 0, `y` DOUBLE NOT NULL DEFAULT 0, `z` DOUBLE NOT NULL DEFAULT 0,
    `loot_amount` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `hostage_count` INT UNSIGNED NOT NULL DEFAULT 0,
    `minigame_done` TINYINT(1) NOT NULL DEFAULT 0,
    `alarm_sent` TINYINT(1) NOT NULL DEFAULT 0,
    `dispatch_call_id` BIGINT UNSIGNED NULL,
    `suspect_description` VARCHAR(512) NOT NULL DEFAULT '',
    `vehicle_plate` VARCHAR(16) NOT NULL DEFAULT '',
    `vehicle_model` VARCHAR(64) NOT NULL DEFAULT '',
    `weapon` TINYINT(1) NOT NULL DEFAULT 0,
    `masked` TINYINT(1) NOT NULL DEFAULT 0,
    `started_at` TIMESTAMP NULL,
    `ends_at` TIMESTAMP NULL,
    `finished_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_activity_sessions_status` (`status`,`ends_at`),
    KEY `idx_activity_sessions_leader` (`leader_citizenid`,`status`),
    KEY `idx_activity_sessions_key` (`activity_key`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_activity_participants` (
    `session_id` BIGINT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `role` VARCHAR(32) NOT NULL DEFAULT 'teilnehmer',
    `reward_claimed` TINYINT(1) NOT NULL DEFAULT 0,
    `joined_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`session_id`,`citizenid`),
    KEY `idx_activity_participants_citizen` (`citizenid`,`joined_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_activity_hostages` (
    `session_id` BIGINT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `taken_by` VARCHAR(32) NOT NULL,
    `released_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`session_id`,`citizenid`),
    KEY `idx_hostages_citizen` (`citizenid`,`released_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_activity_cooldowns` (
    `scope_type` VARCHAR(24) NOT NULL COMMENT 'global/player/location',
    `scope_key` VARCHAR(96) NOT NULL,
    `activity_key` VARCHAR(64) NOT NULL,
    `available_at` TIMESTAMP NOT NULL,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`scope_type`,`scope_key`,`activity_key`),
    KEY `idx_activity_cooldowns_until` (`available_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_activity_log` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `session_id` BIGINT UNSIGNED NULL,
    `activity_key` VARCHAR(64) NOT NULL DEFAULT '',
    `citizenid` VARCHAR(32) NOT NULL DEFAULT '',
    `action` VARCHAR(48) NOT NULL,
    `amount` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `item_key` VARCHAR(64) NOT NULL DEFAULT '',
    `item_amount` INT NOT NULL DEFAULT 0,
    `note` VARCHAR(512) NOT NULL DEFAULT '',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_activity_log_citizen` (`citizenid`,`created_at`),
    KEY `idx_activity_log_session` (`session_id`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_activity_stats` (
    `citizenid` VARCHAR(32) NOT NULL,
    `activity_key` VARCHAR(64) NOT NULL,
    `completions` INT UNSIGNED NOT NULL DEFAULT 0,
    `failures` INT UNSIGNED NOT NULL DEFAULT 0,
    `earned` DECIMAL(14,2) NOT NULL DEFAULT 0,
    `last_at` TIMESTAMP NULL,
    PRIMARY KEY (`citizenid`,`activity_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_wanted_levels` (
    `citizenid` VARCHAR(32) NOT NULL,
    `level` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `reason` VARCHAR(512) NOT NULL DEFAULT '',
    `expires_at` TIMESTAMP NULL,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`),
    KEY `idx_wanted_level` (`level`,`expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_crime_traces` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `session_id` BIGINT UNSIGNED NULL,
    `activity_key` VARCHAR(64) NOT NULL DEFAULT '',
    `citizenid` VARCHAR(32) NOT NULL DEFAULT '' COMMENT 'vermuteter Taeter, wenn bekannt',
    `trace_type` VARCHAR(48) NOT NULL COMMENT 'fingerabdruck/dna/kamera/fussabdruck/fahrzeugspur/werkzeugspur',
    `description` VARCHAR(512) NOT NULL DEFAULT '',
    `x` DOUBLE NOT NULL DEFAULT 0, `y` DOUBLE NOT NULL DEFAULT 0, `z` DOUBLE NOT NULL DEFAULT 0,
    `collected_by` VARCHAR(32) NULL,
    `collected_at` TIMESTAMP NULL,
    `expires_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_traces_open` (`collected_at`,`expires_at`),
    KEY `idx_traces_citizen` (`citizenid`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_witness_reports` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `source` VARCHAR(32) NOT NULL DEFAULT 'npc_zeuge' COMMENT 'npc_zeuge/fehlalarm/alarm',
    `agency` VARCHAR(32) NOT NULL DEFAULT 'police' COMMENT 'police/rettung',
    `event_type` VARCHAR(64) NOT NULL,
    `session_id` BIGINT UNSIGNED NULL,
    `activity_key` VARCHAR(64) NOT NULL DEFAULT '',
    `caller_name` VARCHAR(128) NOT NULL DEFAULT 'NPC-Zeuge',
    `description` VARCHAR(768) NOT NULL DEFAULT '',
    `suspect_description` VARCHAR(512) NOT NULL DEFAULT '',
    `suspect_count` INT UNSIGNED NOT NULL DEFAULT 1,
    `weapon` TINYINT(1) NOT NULL DEFAULT 0,
    `vehicle_model` VARCHAR(64) NOT NULL DEFAULT '',
    `vehicle_plate` VARCHAR(16) NOT NULL DEFAULT '',
    `city_key` VARCHAR(64) NOT NULL DEFAULT 'eisenach',
    `city_name` VARCHAR(128) NOT NULL DEFAULT 'Eisenach',
    `station_label` VARCHAR(191) NOT NULL DEFAULT '',
    `x` DOUBLE NOT NULL DEFAULT 0, `y` DOUBLE NOT NULL DEFAULT 0, `z` DOUBLE NOT NULL DEFAULT 0,
    `dispatch_call_id` BIGINT UNSIGNED NULL,
    `status` VARCHAR(24) NOT NULL DEFAULT 'gemeldet',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_witness_agency` (`agency`,`created_at`),
    KEY `idx_witness_session` (`session_id`),
    KEY `idx_witness_place` (`event_type`,`x`,`y`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_witness_cooldowns` (
    `cooldown_key` VARCHAR(191) NOT NULL,
    `available_at` TIMESTAMP NOT NULL,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`cooldown_key`),
    KEY `idx_witness_cooldowns_until` (`available_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_blackmarket_items` (
    `item_key` VARCHAR(64) NOT NULL,
    `price` DECIMAL(12,2) NOT NULL,
    `stock` INT NOT NULL DEFAULT 10,
    `min_wanted` TINYINT UNSIGNED NOT NULL DEFAULT 0,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    `sort_order` INT UNSIGNED NOT NULL DEFAULT 100,
    PRIMARY KEY (`item_key`),
    KEY `idx_blackmarket_active` (`active`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_fence_prices` (
    `item_key` VARCHAR(64) NOT NULL,
    `price_percent` INT UNSIGNED NOT NULL DEFAULT 45 COMMENT 'Prozent vom Item-Verkaufswert',
    `fixed_price` DECIMAL(12,2) NULL,
    `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`item_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_bribe_offers` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `from_citizenid` VARCHAR(32) NOT NULL,
    `to_citizenid` VARCHAR(32) NOT NULL,
    `amount` DECIMAL(12,2) NOT NULL,
    `status` VARCHAR(24) NOT NULL DEFAULT 'offen',
    `expires_at` TIMESTAMP NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `decided_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`),
    KEY `idx_bribe_to` (`to_citizenid`,`status`,`expires_at`),
    KEY `idx_bribe_from` (`from_citizenid`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_auction_listings` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `seller_citizenid` VARCHAR(32) NOT NULL,
    `item_key` VARCHAR(64) NOT NULL,
    `amount` INT UNSIGNED NOT NULL DEFAULT 1,
    `start_price` DECIMAL(12,2) NOT NULL,
    `current_bid` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `highest_bidder` VARCHAR(32) NULL,
    `status` VARCHAR(24) NOT NULL DEFAULT 'offen',
    `ends_at` TIMESTAMP NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `settled_at` TIMESTAMP NULL,
    PRIMARY KEY (`id`),
    KEY `idx_auction_status` (`status`,`ends_at`),
    KEY `idx_auction_seller` (`seller_citizenid`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_auction_bids` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `listing_id` BIGINT UNSIGNED NOT NULL,
    `bidder_citizenid` VARCHAR(32) NOT NULL,
    `amount` DECIMAL(12,2) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_auction_bids_listing` (`listing_id`,`amount`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_lottery_draws` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `jackpot` DECIMAL(14,2) NOT NULL DEFAULT 0,
    `ticket_price` DECIMAL(12,2) NOT NULL DEFAULT 10,
    `winning_number` INT UNSIGNED NULL,
    `status` VARCHAR(24) NOT NULL DEFAULT 'offen',
    `draw_at` TIMESTAMP NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_lottery_status` (`status`,`draw_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_lottery_tickets` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `draw_id` BIGINT UNSIGNED NOT NULL,
    `citizenid` VARCHAR(32) NOT NULL,
    `number` INT UNSIGNED NOT NULL,
    `price` DECIMAL(12,2) NOT NULL,
    `won_amount` DECIMAL(14,2) NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_lottery_tickets_draw` (`draw_id`,`number`),
    KEY `idx_lottery_tickets_citizen` (`citizenid`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_casino_plays` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `citizenid` VARCHAR(32) NOT NULL,
    `game` VARCHAR(32) NOT NULL DEFAULT 'roulette',
    `bet` DECIMAL(12,2) NOT NULL,
    `choice` VARCHAR(32) NOT NULL,
    `result` VARCHAR(32) NOT NULL,
    `payout` DECIMAL(12,2) NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    KEY `idx_casino_citizen` (`citizenid`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_dating_profiles` (
    `citizenid` VARCHAR(32) NOT NULL,
    `profile_text` VARCHAR(512) NOT NULL DEFAULT '',
    `looking_for` VARCHAR(128) NOT NULL DEFAULT 'Freunde',
    `visible` TINYINT(1) NOT NULL DEFAULT 1,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`),
    KEY `idx_dating_visible` (`visible`,`updated_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_dating_likes` (
    `from_citizenid` VARCHAR(32) NOT NULL,
    `to_citizenid` VARCHAR(32) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`from_citizenid`,`to_citizenid`),
    KEY `idx_dating_likes_to` (`to_citizenid`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


CREATE TABLE IF NOT EXISTS `rp_garden_plots` (
    `citizenid` VARCHAR(32) NOT NULL,
    `plot_key` VARCHAR(64) NOT NULL DEFAULT 'garten_eisenach',
    `crop_item` VARCHAR(64) NOT NULL DEFAULT '',
    `planted_at` TIMESTAMP NULL,
    `ready_at` TIMESTAMP NULL,
    `watered` TINYINT(1) NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`,`plot_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- Dispatch erkennt die Quelle (Spieler, NPC-Zeuge, Fehlalarm, Alarm).
ALTER TABLE `rp_dispatch_calls`
    ADD COLUMN IF NOT EXISTS `source` VARCHAR(32) NOT NULL DEFAULT 'spieler',
    ADD COLUMN IF NOT EXISTS `witness_report_id` BIGINT UNSIGNED NULL,
    ADD INDEX IF NOT EXISTS `idx_dispatch_source` (`source`,`status`,`created_at`);


-- Einstellungen: Zeugen, Balance und neutrale Systeme.
INSERT INTO `rp_settings` (`setting_key`,`value`,`value_type`,`description`) VALUES
('witness_enabled','1','bool','NPC-Zeugen rufen Polizei/Rettung an'),
('witness_chance_crime','65','number','Zeugen-Chance Straftaten Prozent'),
('witness_chance_shots','85','number','Zeugen-Chance Schuesse Prozent'),
('witness_chance_fight','55','number','Zeugen-Chance Schlaegerei Prozent'),
('witness_chance_accident','75','number','Zeugen-Chance Unfall/Verletzte Prozent'),
('witness_delay_min_sec','8','number','NPC-Zeuge minimale Verzoegerung Sekunden'),
('witness_delay_max_sec','35','number','NPC-Zeuge maximale Verzoegerung Sekunden'),
('witness_night_factor_percent','45','number','Nachts Zeugen-Chance mal Prozent'),
('witness_night_start_hour','22','number','Nacht beginnt Stunde'),
('witness_night_end_hour','6','number','Nacht endet Stunde'),
('witness_mask_description_percent','35','number','Maskiert: Beschreibung nur so genau Prozent'),
('witness_false_alarm_chance','3','number','Fehlalarm-Chance Prozent'),
('witness_cooldown_sec','180','number','Cooldown pro Tat/Ort gegen Zeugen-Spam'),
('witness_radius_m','90','number','Zeugenradius fuer Client-Ereignisse Meter'),
('crime_trace_chance','70','number','Chance auf Spur bei Straftat Prozent'),
('crime_trace_expire_minutes','90','number','Spuren verfallen nach Minuten'),
('wanted_decay_minutes','45','number','Fahndungslevel sinkt alle X Minuten um 1'),
('arrest_radius_m','4','number','Festnahme-Reichweite Meter'),
('bribe_expire_sec','120','number','Bestechungsangebot gueltig Sekunden'),
('bribe_witness_chance','35','number','Zeugen-Chance bei Bestechung Prozent'),
('money_laundry_fee_percent','25','number','Geldwaesche Gebuehr Prozent'),
('marked_money_value','100','number','Ein markiertes Geldbuendel ist so viel Euro wert'),
('fence_default_percent','45','number','Hehler zahlt Prozent vom Verkaufswert'),
('blackmarket_restock_stock','10','number','Schwarzmarkt Standardbestand bei SQL-Seed'),
('casino_min_bet','5','number','Casino Mindesteinsatz'),
('casino_max_bet','500','number','Casino Maximaleinsatz'),
('casino_house_edge_percent','5','number','Casino Hausvorteil Prozent'),
('lottery_ticket_price','10','number','Lotterie Lospreis'),
('lottery_jackpot_start','5000','number','Lotterie Start-Jackpot'),
('lottery_draw_hours','24','number','Lotterie Ziehung alle X Stunden'),
('auction_duration_hours','6','number','Auktion Laufzeit Stunden'),
('auction_fee_percent','5','number','Auktionsgebuehr Prozent'),
('garden_grow_minutes','30','number','Garten Wachstum Minuten'),
('bike_rental_fee','15','number','Fahrradverleih Gebuehr'),
('bike_rental_deposit','50','number','Fahrradverleih Kaution'),
('activity_tick_sec','5','number','Aktivitaeten Server-Pruefintervall Sekunden')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),`value_type`=VALUES(`value_type`),`description`=VALUES(`description`);


-- Neue Orte fuer Crime und Alltag. Kategorie activity wird vom Client als
-- Interaktionspunkt gezeigt; crime/neutral steuert die Menuefilterung.
INSERT INTO `rp_locations` (`loc_key`,`category`,`name`,`ref_id`,`x`,`y`,`z`,`heading`,`sprite`,`color`,`city_key`) VALUES
('juwelier_eisenach','activity','Juwelier Eisenach','crime',-320,-210,38,0,617,5,'eisenach'),
('juwelier_gotha','activity','Juwelier Gotha','crime',2015,3735,32.5,0,617,5,'gotha'),
('geldtransporter_route','activity','Geldtransporter-Route Eisenach','crime',-80,-1080,29,0,67,1,'eisenach'),
('parkplatz_altstadt','activity','Parkplatz Altstadt Eisenach','crime',-650,-260,38,0,357,5,'eisenach'),
('wohngebiet_eisenach','activity','Wohngebiet Eisenach','crime',-900,120,52,0,40,5,'eisenach'),
('drogenlabor','activity','Verstecktes Labor ausserhalb Eisenach','crime',-1550,-850,12,0,499,1,'eisenach'),
('drogenverkauf_ecke','activity','Abgelegene Ecke Bahnhof Eisenach','crime',-1080,-2620,20,0,499,1,'eisenach'),
('schwarzmarkt','activity','Schwarzmarkt Eisenach','crime',-420,-1650,25,0,500,1,'eisenach'),
('hehler','activity','Hehler Eisenach','crime',-390,-1680,25,0,500,5,'eisenach'),
('geldwaesche','activity','Waschsalon Eisenach','crime',-360,-1710,25,0,500,2,'eisenach'),
('rennen_start','activity','Illegales Rennen Start Eisenach','crime',-980,-2100,20,0,315,1,'eisenach'),
('rennen_ziel','activity','Illegales Rennen Ziel Wartburg','crime',-1450,520,90,0,315,2,'eisenach'),
('schmuggel_start','activity','Schmuggel Treffpunkt Eisenach','crime',-1200,-2500,20,0,500,1,'eisenach'),
('schmuggel_ziel','activity','Schmuggel Treffpunkt Gotha','crime',1748,3538,35,0,500,1,'gotha'),
('gefaengnis_ausbruch','activity','Gefängnis Eisenach/Gotha','crime',1641,2571,45,0,60,1,'gotha'),
('angelplatz_hoersel','activity','Angelplatz Hörsel Eisenach','neutral',-1350,-450,8,0,68,3,'eisenach'),
('jagdgebiet_thueringer_wald','activity','Jagdgebiet Thüringer Wald','neutral',-1900,600,80,0,141,2,'eisenach'),
('bergbau_stollen','activity','Alter Stollen Eisenach','neutral',-1750,-300,35,0,478,5,'eisenach'),
('wald_holzfaellen','activity','Wald bei Eisenach','neutral',-1600,250,60,0,141,2,'eisenach'),
('bauernhof_eisenach','activity','Bauernhof Eisenach','neutral',-1200,-650,25,0,141,2,'eisenach'),
('schatzsuche_wartburg','activity','Schatzsuche Wartburg','neutral',-1450,520,90,0,478,46,'eisenach'),
('foto_spot_wartburg','activity','Foto-Spot Wartburg','neutral',-1450,520,90,0,135,46,'eisenach'),
('zeitung_depot','activity','Zeitungsdepot Eisenach','neutral',-300,-980,29,0,351,5,'eisenach'),
('strassenmusik_markt','activity','Straßenmusik Marktplatz Eisenach','neutral',-540,-230,38,0,136,5,'eisenach'),
('fitnessstudio_eisenach','activity','Fitnessstudio Eisenach','neutral',-700,-350,38,0,311,2,'eisenach'),
('schwimmbad_eisenach','activity','Schwimmbad Eisenach','neutral',-850,-500,30,0,68,3,'eisenach'),
('fahrradverleih_bahnhof','activity','Fahrradverleih Bahnhof Eisenach','neutral',-1037,-2738,20,0,348,2,'eisenach'),
('flohmarkt_eisenach','activity','Flohmarkt Eisenach','neutral',-560,-260,38,0,52,5,'eisenach'),
('auktionshaus_eisenach','activity','Auktionshaus Eisenach','neutral',-500,-300,38,0,374,5,'eisenach'),
('lotterie_kiosk','activity','Lotterie-Kiosk Eisenach','neutral',-1045,-2750,20,0,52,2,'eisenach'),
('casino_eisenach','activity','Casino Eisenach (light)','neutral',-450,-350,38,0,617,46,'eisenach'),
('dating_cafe','activity','Dating-Café Eisenach','neutral',-560,-260,38,0,136,6,'eisenach'),
('tierheim_aktivitaet','activity','Tierheim Eisenach','neutral',-700,-1000,29,0,141,6,'eisenach'),
('garten_eisenach','activity','Gemeinschaftsgarten Eisenach','neutral',-950,-100,45,0,141,2,'eisenach'),
('angelplatz_gotha','activity','Angelplatz Gotha','neutral',2100,3900,32,0,68,3,'gotha'),
('flohmarkt_gotha','activity','Flohmarkt Hauptmarkt Gotha','neutral',1968,3748,32.2,0,52,5,'gotha'),
('fitnessstudio_gotha','activity','Fitnessstudio Gotha','neutral',2050,3700,32.5,0,311,2,'gotha')
ON DUPLICATE KEY UPDATE `category`=VALUES(`category`),`name`=VALUES(`name`),`ref_id`=VALUES(`ref_id`),
`x`=VALUES(`x`),`y`=VALUES(`y`),`z`=VALUES(`z`),`heading`=VALUES(`heading`),
`sprite`=VALUES(`sprite`),`color`=VALUES(`color`),`city_key`=VALUES(`city_key`),`active`=1;


-- Neue Items mit eigenen SVG-Bildern.
INSERT INTO `rp_items` (`item_key`,`label`,`description`,`category`,`weight`,`price`,`sell_price`,`stackable`,`usable`,`need_type`,`need_amount`,`image`,`active`) VALUES
('markiertes_geld','Markiertes Geld','Geldbuendel aus einem Raub. Muss gewaschen werden.','Illegal',500,0,100,1,0,NULL,0,'images/markiertes_geld.svg',1),
('geldtasche','Geldtasche','Tasche voller Bargeld aus einem Ueberfall.','Illegal',2500,0,500,1,0,NULL,0,'images/geldtasche.svg',1),
('goldbarren','Goldbarren','Schwerer Goldbarren aus einem Tresor.','Illegal',1000,0,2500,1,0,NULL,0,'images/goldbarren.svg',1),
('schmuck','Schmuck','Gestohlener Schmuck vom Juwelier.','Illegal',200,0,450,1,0,NULL,0,'images/schmuck.svg',1),
('diamant','Diamant','Kleiner, wertvoller Diamant.','Illegal',50,0,900,1,0,NULL,0,'images/diamant.svg',1),
('luxusuhr','Luxusuhr','Teure Uhr aus einer Vitrine.','Illegal',150,0,650,1,0,NULL,0,'images/luxusuhr.svg',1),
('dietrich','Dietrich-Set','Werkzeug fuer Schloesser. Illegaler Besitz kann auffaellig sein.','Illegal',200,180,60,1,1,NULL,0,'images/dietrich.svg',1),
('hack_tablet','Hack-Tablet','Tablet fuer Tresor- und Alarmanlagen-Minispiele.','Illegal',700,850,300,0,1,NULL,0,'images/hack_tablet.svg',1),
('bohrer','Bohrer','Schwerer Bohrer fuer Tresore und Vitrinen.','Illegal',3500,650,220,0,1,NULL,0,'images/bohrer.svg',1),
('maske','Maske','Verdeckt das Gesicht und verringert Zeugenbeschreibungen.','Illegal',100,60,20,0,1,NULL,0,'images/maske.svg',1),
('handschuhe','Handschuhe','Weniger Fingerabdruecke, aber nicht unsichtbar.','Illegal',100,35,10,1,1,NULL,0,'images/handschuhe.svg',1),
('brecheisen','Brecheisen','Zum Aufhebeln von Tueren und Kisten.','Illegal',1800,120,40,0,1,NULL,0,'images/brecheisen.svg',1),
('gestohlenes_handy','Gestohlenes Handy','Hehlerware. Seriennummer ist heiss.','Illegal',200,0,120,1,0,NULL,0,'images/gestohlenes_handy.svg',1),
('autoteile','Autoteile','Ausgebaute Fahrzeugteile fuer den Hehler.','Illegal',4000,0,280,1,0,NULL,0,'images/autoteile.svg',1),
('drogenpaket','Illegales Paket','Versiegeltes Paket fuer Schmuggel oder Verkauf.','Illegal',800,0,350,1,0,NULL,0,'images/drogenpaket.svg',1),
('chemikalien','Chemikalien','Behaelter fuer ein Labor. Vorsicht, illegal.','Illegal',1000,220,70,1,0,NULL,0,'images/chemikalien.svg',1),
('schmuggelware','Schmuggelware','Ware fuer die Strecke Eisenach-Gotha.','Illegal',1500,0,500,1,0,NULL,0,'images/schmuggelware.svg',1),
('angelrute','Angelrute','Rute fuer die Hoersel und Gothaer Gewaesser.','Freizeit',1200,140,45,0,1,NULL,0,'images/angelrute.svg',1),
('koeder','Köder','Köder fuer Fische.','Freizeit',100,8,2,1,1,NULL,0,'images/koeder.svg',1),
('wildfleisch','Wildfleisch','Frisch aus dem Thueringer Wald.','Essen',900,0,55,1,1,'hunger',45,'images/wildfleisch.svg',1),
('fell','Fell','Fell fuer Verkauf oder Crafting.','Material',700,0,70,1,0,NULL,0,'images/fell.svg',1),
('erz','Erz','Roherz aus dem alten Stollen.','Material',1500,0,65,1,0,NULL,0,'images/erz.svg',1),
('edelstein','Edelstein','Seltener Stein aus dem Bergbau.','Material',100,0,320,1,0,NULL,0,'images/edelstein.svg',1),
('saatgut','Saatgut','Samen fuer Farming und Gartenbau.','Garten',200,25,8,1,1,NULL,0,'images/saatgut.svg',1),
('gemuese','Gemüse','Frisch geerntetes Gemuese.','Essen',500,0,35,1,1,'hunger',30,'images/gemuese.svg',1),
('schatzkarte','Schatzkarte','Alte Karte rund um die Wartburg.','Freizeit',50,90,25,1,1,NULL,0,'images/schatzkarte.svg',1),
('goldmuenze','Goldmünze','Alte Muenze aus einer Schatzsuche.','Freizeit',50,0,180,1,0,NULL,0,'images/goldmuenze.svg',1),
('kamera','Kamera','Kamera fuer Fotografie-Auftraege.','Freizeit',800,420,150,0,1,NULL,0,'images/kamera.svg',1),
('foto','Foto','Verkaufbares Foto von Eisenach oder Gotha.','Freizeit',20,0,45,1,0,NULL,0,'images/foto.svg',1),
('zeitung','Zeitung','Aktuelle Eisenacher Zeitung zum Austragen.','Alltag',100,2,0.5,1,1,NULL,0,'images/zeitung.svg',1),
('gitarre','Gitarre','Instrument fuer Strassenmusik.','Freizeit',2500,260,90,0,1,NULL,0,'images/gitarre.svg',1),
('fitness_pass','Fitness-Pass','Monatspass fuer das Fitnessstudio.','Freizeit',20,45,0,0,1,NULL,0,'images/fitness_pass.svg',1),
('badehose','Badesachen','Fuer das Schwimmbad Eisenach.','Freizeit',300,35,10,0,1,NULL,0,'images/badehose.svg',1),
('fahrrad_ticket','Fahrrad-Ticket','Beleg fuer ein geliehenes Fahrrad.','Alltag',20,15,0,1,0,NULL,0,'images/fahrrad_ticket.svg',1),
('flohmarkt_ware','Flohmarkt-Ware','Kiste mit verkaufbaren Sachen.','Alltag',2000,0,60,1,0,NULL,0,'images/flohmarkt_ware.svg',1),
('lotterie_los','Lotterie-Los','Los fuer die Eisenach-Lotterie.','Freizeit',10,10,0,1,1,NULL,0,'images/lotterie_los.svg',1),
('casino_chip','Casino-Chip','Chip fuer das Casino light.','Freizeit',20,25,25,1,1,NULL,0,'images/casino_chip.svg',1),
('gartenwerkzeug','Gartenwerkzeug','Werkzeug fuer Gartenbau und Farming.','Garten',1500,85,30,0,1,NULL,0,'images/gartenwerkzeug.svg',1),
('duenger','Dünger','Laesst Pflanzen schneller wachsen.','Garten',1000,30,10,1,1,NULL,0,'images/duenger.svg',1),
('blumen','Blumen','Frische Blumen aus dem Garten.','Garten',300,0,28,1,1,NULL,0,'images/blumen.svg',1)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`description`=VALUES(`description`),`category`=VALUES(`category`),
`weight`=VALUES(`weight`),`price`=VALUES(`price`),`sell_price`=VALUES(`sell_price`),
`stackable`=VALUES(`stackable`),`usable`=VALUES(`usable`),`need_type`=VALUES(`need_type`),
`need_amount`=VALUES(`need_amount`),`image`=VALUES(`image`),`active`=1;


-- Aktivitaeten-Katalog. reward_amount wird bei Crime als Gesamtbeute auf das
-- Team verteilt; reward_item bekommt jeder anwesende Teilnehmer.
INSERT INTO `rp_activities`
(`activity_key`,`label`,`category`,`description`,`loc_key`,`finish_loc_key`,`city_key`,`radius_m`,`min_police`,`min_team`,`max_team`,`duration_sec`,`gather_sec`,`global_cooldown_sec`,`player_cooldown_sec`,`reward_min`,`reward_max`,`reward_item`,`item_min`,`item_max`,`required_item`,`required_amount`,`consume_required`,`entry_fee`,`success_chance`,`alarm`,`witness_chance`,`wanted_level`,`fine_min`,`fine_max`,`jail_min`,`jail_max`,`schufa_delta`,`skill`,`xp`,`minigame`,`sort_order`) VALUES
('bankraub_eisenach','Bankraub Sparkasse Eisenach','crime','Team, Geiseln optional, Tresor-Hack, markiertes Geld, Alarm und Flucht.','bank_sparkasse','','eisenach',45,2,2,5,180,180,3600,7200,0,0,'markiertes_geld',45,90,'hack_tablet',1,0,0,82,1,80,5,5000,15000,45,90,-90,'handwerk',80,'tresor',10),
('bankraub_gotha','Bankraub Sparkasse Gotha','crime','Tresor der Sparkasse Gotha. Meldung an Polizeiinspektion Gotha.','bank_gotha','','gotha',45,2,2,5,180,180,3600,7200,0,0,'markiertes_geld',40,80,'hack_tablet',1,0,0,82,1,75,5,5000,14000,45,90,-90,'handwerk',80,'tresor',11),
('juwelenraub_eisenach','Juwelenraub Eisenach','crime','Vitrinen knacken, Schmuck und Diamanten einsacken, Alarm droht.','juwelier_eisenach','','eisenach',35,2,1,4,120,120,2700,5400,0,0,'schmuck',3,7,'bohrer',1,0,0,85,1,75,4,3000,9000,30,60,-70,'handwerk',60,'vitrine',20),
('juwelenraub_gotha','Juwelenraub Gotha','crime','Juwelier am Hauptmarkt Gotha. Polizeiinspektion Gotha wird alarmiert.','juwelier_gotha','','gotha',35,2,1,4,120,120,2700,5400,0,0,'schmuck',3,6,'bohrer',1,0,0,85,1,70,4,3000,8500,30,60,-70,'handwerk',60,'vitrine',21),
('tankstellen_ueberfall','Tankstellen-Überfall','crime','Kasse der Tankstelle Eisenach ausrauben.','shop_tankstelle','','eisenach',30,1,1,3,60,60,1200,3600,350,900,'',0,0,'maske',1,0,0,88,1,65,3,1000,3500,15,35,-45,'',35,'',30),
('shop_ueberfall','Shop-Überfall','crime','Supermarkt-Kasse in Eisenach ausrauben.','shop_supermarkt','','eisenach',30,1,1,3,60,60,1200,3600,300,800,'',0,0,'maske',1,0,0,88,1,65,3,1000,3200,15,35,-45,'',35,'',31),
('geldtransporter','Geldtransporter überfallen','crime','Geldtransporter stoppen und Geldtaschen sichern.','geldtransporter_route','','eisenach',55,3,3,6,180,180,5400,10800,0,0,'geldtasche',3,6,'hack_tablet',1,0,0,78,1,85,5,6000,18000,50,100,-100,'fahren',90,'tresor',40),
('autodiebstahl','Autodiebstahl','crime','Fahrzeug am Parkplatz knacken und Teile/Beute sichern.','parkplatz_altstadt','','eisenach',40,1,1,3,90,60,1500,3600,0,0,'autoteile',1,3,'dietrich',1,0,0,84,0,60,3,1200,4500,20,45,-50,'handwerk',45,'schloss',50),
('hauseinbruch','Hauseinbruch','crime','In ein Wohnhaus einbrechen. Alarmanlagen und Zeugen sind Gefahr.','wohngebiet_eisenach','','eisenach',45,1,1,3,120,60,1800,5400,500,1800,'schmuck',0,2,'dietrich',1,0,0,80,0,55,4,2000,7000,30,60,-65,'handwerk',55,'schloss',60),
('drogenlabor','Drogenlabor','crime','Illegale Pakete herstellen. Chemikalien werden verbraucht.','drogenlabor','','eisenach',40,1,1,4,180,60,2700,7200,0,0,'drogenpaket',2,5,'chemikalien',2,1,0,86,0,35,4,2500,8000,35,70,-70,'handwerk',60,'',70),
('drogenverkauf','Drogenverkauf','crime','Illegale Pakete an der Ecke verkaufen. Zeugen/Polizei moeglich.','drogenverkauf_ecke','','eisenach',30,1,1,2,60,30,900,2700,600,1400,'',0,0,'drogenpaket',1,1,0,82,0,50,3,1500,5000,20,50,-55,'verkauf',40,'',71),
('schwarzmarkt_besuch','Schwarzmarkt-Handel','crime','Illegale Waren kaufen oder Kontakte pflegen. Kauf per /schwarzmarkt.','schwarzmarkt','','eisenach',30,0,1,4,30,30,300,900,0,0,'',0,0,'',0,0,0,100,0,25,1,500,2000,5,15,-20,'verkauf',15,'',80),
('illegales_rennen','Illegales Rennen','crime','Rennen Eisenach zur Wartburg. Zielbereich rechtzeitig erreichen.','rennen_start','rennen_ziel','eisenach',70,1,2,8,240,120,1800,3600,800,2500,'',0,0,'',0,0,100,90,0,65,3,1000,4000,10,30,-35,'fahren',60,'',90),
('schmuggel','Schmuggel Eisenach-Gotha','crime','Schmuggelware von Eisenach nach Gotha bringen.','schmuggel_start','schmuggel_ziel','eisenach',60,1,1,4,300,60,2700,7200,1200,3000,'',0,0,'schmuggelware',1,1,0,84,0,45,4,2500,8000,30,60,-65,'fahren',70,'',100),
('bestechung','Bestechung','crime','Beamten bestechen: /bestechen ID BETRAG. Annahme ist riskant.','polizei','','eisenach',35,0,1,2,30,30,600,3600,0,0,'',0,0,'',0,0,0,100,0,35,3,1500,6000,20,50,-60,'verkauf',30,'',110),
('gefaengnisausbruch','Gefängnisausbruch','crime','Event: Ausbruch aus dem Gefängnis, nur mit genug Polizei online.','gefaengnis_ausbruch','','gotha',60,3,1,5,180,120,7200,14400,0,0,'',0,0,'dietrich',1,0,0,65,1,90,5,5000,15000,60,120,-100,'sport',90,'schloss',120),
('geldwaesche','Geldwäsche','crime','Markiertes Geld im Waschsalon waschen. Gebuehr in SQL.','geldwaesche','','eisenach',30,1,1,3,90,30,900,3600,0,0,'',0,0,'markiertes_geld',5,1,0,92,0,30,3,1500,6000,20,50,-55,'verkauf',40,'',130),
('hehler_verkauf','Hehler-Verkauf','crime','Beute beim Hehler verkaufen: /hehler ITEM ANZAHL.','hehler','','eisenach',30,0,1,4,30,30,300,900,0,0,'',0,0,'',0,0,0,100,0,25,2,800,3000,10,25,-35,'verkauf',20,'',140),
('angeln','Angeln','neutral','An der Hoersel fischen. Angelschein, Rute und Koeder helfen.','angelplatz_hoersel','','eisenach',35,0,1,6,60,30,300,900,40,140,'fisch',1,3,'angelrute',1,0,0,88,0,0,0,0,0,0,0,0,'sport',25,'',200),
('jagen','Jagen','neutral','Im Thueringer Wald jagen und Fleisch/Fell sichern.','jagdgebiet_thueringer_wald','','eisenach',70,0,1,4,120,30,900,3600,80,220,'wildfleisch',1,2,'',0,0,0,80,0,0,0,0,0,0,0,0,'sport',35,'',210),
('bergbau','Bergbau','neutral','Erz und seltene Edelsteine im alten Stollen abbauen.','bergbau_stollen','','eisenach',45,0,1,5,120,30,600,1800,70,200,'erz',2,5,'werkzeug',1,0,0,86,0,0,0,0,0,0,0,0,'handwerk',35,'',220),
('holzfaellen','Holzfällen','neutral','Holz im Wald bei Eisenach schlagen.','wald_holzfaellen','','eisenach',55,0,1,5,90,30,600,1800,50,150,'holz',2,5,'werkzeug',1,0,0,90,0,0,0,0,0,0,0,0,'handwerk',30,'',230),
('farming','Farming','neutral','Auf dem Bauernhof arbeiten und Gemuese ernten.','bauernhof_eisenach','','eisenach',55,0,1,6,120,30,900,3600,60,180,'gemuese',2,5,'saatgut',1,1,0,90,0,0,0,0,0,0,0,0,'handwerk',35,'',240),
('schatzsuche','Schatzsuche','neutral','Mit Schatzkarte rund um die Wartburg suchen.','schatzsuche_wartburg','','eisenach',70,0,1,4,120,30,1800,7200,100,600,'goldmuenze',0,3,'schatzkarte',1,1,0,75,0,0,0,0,0,0,0,0,'sport',40,'',250),
('fotografie','Fotografie','neutral','Fotos von Wartburg/Eisenach fuer Auftraggeber machen.','foto_spot_wartburg','','eisenach',60,0,1,4,60,30,600,1800,50,180,'foto',1,3,'kamera',1,0,0,92,0,0,0,0,0,0,0,0,'verkauf',25,'',260),
('zeitungsaustragen','Zeitungsaustragen','neutral','Zeitungen vom Depot in der Stadt verteilen.','zeitung_depot','','eisenach',60,0,1,6,120,30,900,3600,45,120,'',0,0,'zeitung',5,1,0,95,0,0,0,0,0,0,0,0,'sport',25,'',270),
('strassenmusik','Straßenmusik','neutral','Am Marktplatz musizieren und Trinkgeld sammeln.','strassenmusik_markt','','eisenach',35,0,1,4,90,30,600,1800,30,160,'',0,0,'gitarre',1,0,0,90,0,0,0,0,0,0,0,0,'verkauf',25,'',280),
('fitnessstudio','Fitnessstudio','neutral','Trainieren, Stress abbauen und Sport-XP sammeln.','fitnessstudio_eisenach','','eisenach',35,0,1,8,90,30,600,1800,0,0,'',0,0,'fitness_pass',1,0,10,100,0,0,0,0,0,0,0,0,'sport',40,'',290),
('schwimmen','Schwimmen','neutral','Bahnen im Schwimmbad Eisenach schwimmen.','schwimmbad_eisenach','','eisenach',40,0,1,8,90,30,600,1800,0,0,'',0,0,'badehose',1,0,8,100,0,0,0,0,0,0,0,0,'sport',35,'',300),
('fahrradverleih','Fahrradverleih','neutral','Fahrrad am Bahnhof leihen: /fahrradverleih mieten|zurueck.','fahrradverleih_bahnhof','','eisenach',35,0,1,6,30,30,300,900,0,0,'fahrrad_ticket',1,1,'',0,0,0,100,0,0,0,0,0,0,0,0,'sport',10,'',310),
('flohmarkt','Flohmarkt','neutral','Ware auf dem Flohmarkt verkaufen.','flohmarkt_eisenach','','eisenach',40,0,1,8,90,30,900,3600,40,220,'',0,0,'flohmarkt_ware',1,1,0,88,0,0,0,0,0,0,0,0,'verkauf',30,'',320),
('auktionen','Auktionen','neutral','Im Auktionshaus bieten und einstellen: /auktion.','auktionshaus_eisenach','','eisenach',35,0,1,12,30,30,300,900,0,0,'',0,0,'',0,0,0,100,0,0,0,0,0,0,0,0,'verkauf',15,'',330),
('lotterie','Lotterie','neutral','Los kaufen und auf die Ziehung hoffen: /lotterie.','lotterie_kiosk','','eisenach',30,0,1,12,30,30,300,900,0,0,'lotterie_los',1,1,'',0,0,0,100,0,0,0,0,0,0,0,0,'',5,'',340),
('casino_light','Casino light','neutral','Roulette light mit kleinen Einsaetzen: /casino BETRAG rot|schwarz|zahl.','casino_eisenach','','eisenach',35,0,1,12,30,30,300,900,0,0,'',0,0,'',0,0,0,100,0,0,0,0,0,0,0,0,'',5,'',350),
('dating_app','Dating-App','neutral','Profil im Handy/Cafe pflegen und Matches finden: /dating.','dating_cafe','','eisenach',35,0,1,12,30,30,300,900,0,0,'',0,0,'',0,0,0,100,0,0,0,0,0,0,0,0,'verkauf',10,'',360),
('haustier_pflege','Haustiere pflegen','neutral','Im Tierheim helfen oder eigenes Tier pflegen.','tierheim_aktivitaet','','eisenach',40,0,1,6,90,30,900,3600,35,110,'',0,0,'tierfutter',1,1,0,95,0,0,0,0,0,0,0,0,'sport',25,'',370),
('gartenbau','Gartenbau','neutral','Im Gemeinschaftsgarten pflanzen, giessen und ernten: /garten.','garten_eisenach','','eisenach',45,0,1,8,90,30,900,3600,40,150,'gemuese',1,4,'saatgut',1,1,0,90,0,0,0,0,0,0,0,0,'handwerk',30,'',380)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`category`=VALUES(`category`),`description`=VALUES(`description`),
`loc_key`=VALUES(`loc_key`),`finish_loc_key`=VALUES(`finish_loc_key`),`city_key`=VALUES(`city_key`),
`radius_m`=VALUES(`radius_m`),`min_police`=VALUES(`min_police`),`min_team`=VALUES(`min_team`),`max_team`=VALUES(`max_team`),
`duration_sec`=VALUES(`duration_sec`),`gather_sec`=VALUES(`gather_sec`),
`global_cooldown_sec`=VALUES(`global_cooldown_sec`),`player_cooldown_sec`=VALUES(`player_cooldown_sec`),
`reward_min`=VALUES(`reward_min`),`reward_max`=VALUES(`reward_max`),`reward_item`=VALUES(`reward_item`),
`item_min`=VALUES(`item_min`),`item_max`=VALUES(`item_max`),`required_item`=VALUES(`required_item`),
`required_amount`=VALUES(`required_amount`),`consume_required`=VALUES(`consume_required`),`entry_fee`=VALUES(`entry_fee`),
`success_chance`=VALUES(`success_chance`),`alarm`=VALUES(`alarm`),`witness_chance`=VALUES(`witness_chance`),
`wanted_level`=VALUES(`wanted_level`),`fine_min`=VALUES(`fine_min`),`fine_max`=VALUES(`fine_max`),
`jail_min`=VALUES(`jail_min`),`jail_max`=VALUES(`jail_max`),`schufa_delta`=VALUES(`schufa_delta`),
`skill`=VALUES(`skill`),`xp`=VALUES(`xp`),`minigame`=VALUES(`minigame`),`sort_order`=VALUES(`sort_order`),`active`=1;


INSERT INTO `rp_blackmarket_items` (`item_key`,`price`,`stock`,`sort_order`) VALUES
('dietrich',180,20,10),('hack_tablet',850,6,20),('bohrer',650,6,30),('maske',60,30,40),
('handschuhe',35,40,50),('brecheisen',120,15,60),('chemikalien',220,12,70),('schmuggelware',400,8,80)
ON DUPLICATE KEY UPDATE `price`=VALUES(`price`),`stock`=GREATEST(`stock`,VALUES(`stock`)),
`sort_order`=VALUES(`sort_order`),`active`=1;


INSERT INTO `rp_fence_prices` (`item_key`,`price_percent`,`fixed_price`) VALUES
('schmuck',45,NULL),('diamant',50,NULL),('luxusuhr',45,NULL),('goldbarren',55,NULL),
('gestohlenes_handy',45,NULL),('autoteile',50,NULL),('drogenpaket',60,NULL),
('schmuggelware',55,NULL),('geldtasche',70,NULL)
ON DUPLICATE KEY UPDATE `price_percent`=VALUES(`price_percent`),`fixed_price`=VALUES(`fixed_price`),`active`=1;


INSERT INTO `rp_fines_catalog` (`offense_key`,`label`,`min_amount`,`max_amount`) VALUES
('bankraub','Bankraub',5000,15000),('juwelenraub','Juwelenraub',3000,9000),
('ueberfall','Ueberfall',1000,3500),('einbruch','Einbruch',2000,7000),
('autodiebstahl','Autodiebstahl',1200,4500),('drogenhandel','Drogenhandel',1500,8000),
('schmuggel','Schmuggel',2500,8000),('bestechung','Bestechung',1500,6000),
('gefaengnisausbruch','Gefängnisausbruch',5000,15000),('geldwaesche','Geldwäsche',1500,6000),
('fahrerflucht','Unfall mit Fahrerflucht',500,3000)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`min_amount`=VALUES(`min_amount`),
`max_amount`=VALUES(`max_amount`),`active`=1;


INSERT INTO `rp_texts` (`text_key`,`title`,`body`) VALUES
('hilfe_aktivitaeten','Aktivitäten & Crime','/aktivitaeten zeigt neutrale und boese Aktionen mit Ort/Wegpunkt. Start am Ort mit [E] oder /aktivitaet KEY. Team: /aktivitaet beitreten ID, Leiter /aktivitaet los, Status /aktivitaet status, Abbruch /aktivitaet abbrechen. Grosse Raube brauchen Mindest-Polizei online, Cooldowns und oft Werkzeug. Beute wie markiertes Geld muss gewaschen (/geldwaesche) oder beim Hehler verkauft werden (/hehler ITEM ANZAHL). Schwarzmarkt: /schwarzmarkt. Neutral: Angeln, Jagen, Bergbau, Holz, Farming, Schatzsuche, Foto, Zeitung, Musik, Fitness, Schwimmen, Fahrrad, Flohmarkt, Auktion, Lotterie, Casino light, Dating, Haustiere, Garten.'),
('hilfe_zeugen','NPC-Zeugen & Notrufe','NPC-Zeugen in der Naehe von Bankraub, Juwelenraub, Ueberfall, Einbruch, Autodiebstahl, Schuessen, Schlaegerei und Unfall mit Fahrerflucht rufen nach kurzer Verzoegerung die Polizei (110) an: Ort, Tat, Taeterbeschreibung, Anzahl, Waffen, Fahrzeug/Kennzeichen wenn sichtbar. Maskierung verringert die Beschreibung, nachts gibt es weniger Zeugen. In Gotha geht die Meldung an die Polizeiinspektion Gotha. Bei Verletzten/Unfaellen rufen NPCs auch Rettung 112. Polizei sieht Quelle NPC-Zeuge im Dispatch/MDT und mit /zeugen die letzten Meldungen. Fehlalarme sind selten moeglich.'),
('hilfe_fahndung','Fahndung, Spuren & Festnahme','/fahndung zeigt dein Fahndungslevel. Polizei: /spuren zeigt offene Spuren in der Naehe, /spuren sammeln sichert sie als Beweis. Festnahme durch Polizei im Dienst: /festnehmen ID GRUND. Folgen: Haft, Kaution, Bussgeld/Schulden, Gerichtstermin und Schufa-Minus. Geiseln bei Rauben: /geisel nehmen ID, /geisel frei; Polizei kann /verhandeln ID TEXT. Bestechung: /bestechen ID BETRAG, Ziel /bestechung annehmen|ablehnen.')
ON DUPLICATE KEY UPDATE `title`=VALUES(`title`),`body`=VALUES(`body`);


INSERT IGNORE INTO `rp_announcements` (`body`,`sort_order`) VALUES
('Neu: /aktivitaeten - Bankraub, Juwelenraub, Angeln, Farming, Casino light und vieles mehr.',10),
('NPC-Zeugen rufen bei Straftaten die Polizei an. Maske hilft, ist aber kein Freifahrtschein.',11);


INSERT INTO `rp_migrations` (`version`) VALUES ('10_aktivitaeten_crime_zeugen')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);

-- ============================================================
-- Stufe: 11_fehlende_teile.sql
-- ============================================================


-- 1) ox_target-Ziele: Labels/Aktionen aus SQL, Orte aus rp_locations
CREATE TABLE IF NOT EXISTS rp_target_points (
  point_key VARCHAR(80) PRIMARY KEY, loc_key VARCHAR(64) NOT NULL,
  label VARCHAR(128) NOT NULL, icon VARCHAR(64) NOT NULL DEFAULT 'fa-solid fa-hand',
  action_key VARCHAR(48) NOT NULL, command_hint VARCHAR(80) NOT NULL DEFAULT '',
  radius DECIMAL(5,2) NOT NULL DEFAULT 2.50, job_required VARCHAR(48) NOT NULL DEFAULT '',
  active TINYINT(1) NOT NULL DEFAULT 1, INDEX idx_target_loc (loc_key, active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_target_points (point_key,loc_key,label,icon,action_key,command_hint,radius) VALUES
 ('jobcenter','jobcenter','Jobcenter oeffnen','fa-solid fa-briefcase','jobcenter','/jobcenter',3),
 ('rathaus','rathaus','Rathaus / Fraktionen','fa-solid fa-landmark','fraktion','/fraktion',3),
 ('polizei','polizei','Polizei Eisenach','fa-solid fa-shield-halved','polizei','/mdt',3),
 ('klinikum','klinikum','St. Georg Klinikum','fa-solid fa-hospital','klinikum','/dienst',3),
 ('handyladen','handyladen','Handyladen','fa-solid fa-mobile-screen','handyladen','/handyladen',3),
 ('autohaus','autohaus','Autohaus','fa-solid fa-car','autohaus','/autohaus',4),
 ('werkbank','werkbank','Werkbank / Crafting','fa-solid fa-screwdriver-wrench','crafting','/crafting',3),
 ('makler','makler','Immobilien Eisenach','fa-solid fa-house','makler','/haeuserliste',3)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),action_key=VALUES(action_key),command_hint=VALUES(command_hint),radius=VALUES(radius),active=1;

-- Alle weiteren Orte automatisch als Zielpunkte (Label = Ortsname aus SQL)
INSERT IGNORE INTO rp_target_points (point_key,loc_key,label,icon,action_key,command_hint,radius)
SELECT CONCAT('loc_',loc_key),loc_key,name,'fa-solid fa-location-dot','ort',CONCAT('/orte ',loc_key),3
FROM rp_locations WHERE active=1 AND category IN ('place','shop','bank','garage','dealer','clothing','restaurant','phoneshop','jobcenter','makler','workshop','workbench','activity');


-- 2) ox_inventory-Stashes (Definitionen in SQL; ox_inventory verwaltet Inhalte)
CREATE TABLE IF NOT EXISTS rp_stashes (
  stash_key VARCHAR(96) PRIMARY KEY, stash_type ENUM('haus','firma','gang','polizei','npc','allgemein') NOT NULL,
  owner_ref VARCHAR(96) NOT NULL DEFAULT '', label VARCHAR(128) NOT NULL,
  slots INT NOT NULL DEFAULT 50, max_weight INT NOT NULL DEFAULT 100000,
  loc_key VARCHAR(64) NOT NULL DEFAULT '', job_required VARCHAR(48) NOT NULL DEFAULT '',
  active TINYINT(1) NOT NULL DEFAULT 1, INDEX idx_stash_type (stash_type, owner_ref)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_stashes (stash_key,stash_type,owner_ref,label,slots,max_weight,loc_key,job_required) VALUES
 ('polizei_assevaten_eisenach','polizei','eisenach','Asservatenkammer Polizei Eisenach',200,500000,'polizei','police'),
 ('polizei_assevaten_gotha','polizei','gotha','Asservatenkammer Polizei Gotha',200,500000,'gotha_polizei','police'),
 ('rettung_lager','allgemein','klinikum','Medizinlager St. Georg Klinikum',100,200000,'klinikum','ambulance'),
 ('feuerwehr_lager','allgemein','feuerwehr','Geraetelager Feuerwehr Eisenach',100,200000,'','feuerwehr')
ON DUPLICATE KEY UPDATE label=VALUES(label),slots=VALUES(slots),max_weight=VALUES(max_weight),loc_key=VALUES(loc_key),job_required=VALUES(job_required),active=1;

-- Fallback-Inhalte, falls ox_inventory nicht laeuft (gleiche SQL-Wahrheit)
CREATE TABLE IF NOT EXISTS rp_stash_items (
  stash_key VARCHAR(96) NOT NULL, item VARCHAR(64) NOT NULL, amount INT NOT NULL DEFAULT 0,
  PRIMARY KEY (stash_key,item), INDEX idx_stash_item (item)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- 3) pma-voice / Funkkanaele
CREATE TABLE IF NOT EXISTS rp_radio_channels (
  channel INT PRIMARY KEY, label VARCHAR(96) NOT NULL, job VARCHAR(48) NOT NULL DEFAULT '',
  encrypted TINYINT(1) NOT NULL DEFAULT 1, active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_radio_channels (channel,label,job,encrypted) VALUES
 (1,'Leitstelle Eisenach (110/112)','leitstelle',1),(2,'Polizei Eisenach','police',1),
 (3,'Rettungsdienst St. Georg','ambulance',1),(4,'Feuerwehr Eisenach','feuerwehr',1),
 (5,'Polizei Gotha','police',1),(6,'Rettung Gotha','ambulance',1),
 (7,'Stadtverwaltung / Gericht','richter',1),(8,'Opel-Werk Schichtfunk','opel',0),
 (9,'Taxi Eisenach','taxi',0),(10,'Stadtverkehr Eisenach','bus',0)
ON DUPLICATE KEY UPDATE label=VALUES(label),job=VALUES(job),encrypted=VALUES(encrypted),active=1;

CREATE TABLE IF NOT EXISTS rp_radio_log (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(32) NOT NULL,
  channel INT NOT NULL, action VARCHAR(32) NOT NULL, created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_radio_log (citizenid,created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- 4) Tuning + Fahrzeug-Schluessel vertieft
CREATE TABLE IF NOT EXISTS rp_tuning_catalog (
  tuning_key VARCHAR(48) PRIMARY KEY, label VARCHAR(96) NOT NULL,
  category ENUM('optik','leistung','sicherheit') NOT NULL, price DECIMAL(12,2) NOT NULL,
  mod_type INT NOT NULL DEFAULT -1, mod_index INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_tuning_catalog (tuning_key,label,category,price,mod_type,mod_index) VALUES
 ('spoiler','Spoiler','optik',850,0,2),('frontschuerze','Frontschuerze','optik',650,1,1),
 ('heckschuerze','Heckschuerze','optik',650,2,1),('seitenschweller','Seitenschweller','optik',450,3,1),
 ('auspuff_sport','Sportauspuff','optik',700,4,1),('felgen_sport','Sportfelgen','optik',1200,23,5),
 ('lack_metallic','Metallic-Lackierung','optik',900,-1,0),('scheiben_toenung','Scheibentoenung','optik',400,-1,1),
 ('motor_stufe1','Motor Stufe 1','leistung',3500,11,0),('motor_stufe2','Motor Stufe 2','leistung',6500,11,1),
 ('motor_stufe3','Motor Stufe 3','leistung',11000,11,2),('turbo','Turbolader','leistung',7500,18,0),
 ('getriebe_sport','Sportgetriebe','leistung',2800,13,1),('bremsen_sport','Sportbremsen','sicherheit',1800,12,1),
 ('fahrwerk_sport','Sportfahrwerk','leistung',2200,15,1),('panzerung','Verstaerkte Karosserie','sicherheit',5000,16,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),category=VALUES(category),price=VALUES(price),mod_type=VALUES(mod_type),mod_index=VALUES(mod_index),active=1;

CREATE TABLE IF NOT EXISTS rp_vehicle_tuning (
  vehicle_id BIGINT UNSIGNED NOT NULL, tuning_key VARCHAR(48) NOT NULL,
  installed_by VARCHAR(32) NOT NULL DEFAULT '', price_paid DECIMAL(12,2) NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (vehicle_id,tuning_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

ALTER TABLE rp_vehicle_keys ADD COLUMN IF NOT EXISTS is_owner TINYINT(1) NOT NULL DEFAULT 0;

ALTER TABLE rp_vehicle_keys ADD COLUMN IF NOT EXISTS shared_by VARCHAR(32) NOT NULL DEFAULT '';

ALTER TABLE rp_vehicle_keys ADD COLUMN IF NOT EXISTS expires_at TIMESTAMP NULL;


-- 5) Rechnungs-System (Polizei/Medic/Mechaniker u.a., Schulden/Schufa bei Nichtzahlung)
CREATE TABLE IF NOT EXISTS rp_invoices (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, issuer_citizenid VARCHAR(32) NOT NULL,
  issuer_job VARCHAR(48) NOT NULL DEFAULT '', target_citizenid VARCHAR(32) NOT NULL,
  amount DECIMAL(12,2) NOT NULL, reason VARCHAR(255) NOT NULL DEFAULT '',
  status ENUM('offen','bezahlt','storniert','inkasso') NOT NULL DEFAULT 'offen',
  due_at TIMESTAMP NULL, paid_at TIMESTAMP NULL, debt_id BIGINT UNSIGNED NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_invoice_target (target_citizenid,status), INDEX idx_invoice_issuer (issuer_citizenid,created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- 6) Gangs (selbst gebaut, alles SQL)
CREATE TABLE IF NOT EXISTS rp_gangs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, gang_key VARCHAR(48) NOT NULL UNIQUE,
  label VARCHAR(96) NOT NULL, leader_citizenid VARCHAR(32) NOT NULL,
  balance DECIMAL(14,2) NOT NULL DEFAULT 0, color VARCHAR(16) NOT NULL DEFAULT 'gruen',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_gang_ranks (
  gang_id BIGINT UNSIGNED NOT NULL, grade INT NOT NULL, label VARCHAR(64) NOT NULL,
  can_invite TINYINT(1) NOT NULL DEFAULT 0, can_kick TINYINT(1) NOT NULL DEFAULT 0,
  can_stash TINYINT(1) NOT NULL DEFAULT 1, can_money TINYINT(1) NOT NULL DEFAULT 0,
  PRIMARY KEY (gang_id,grade)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_gang_members (
  citizenid VARCHAR(32) PRIMARY KEY, gang_id BIGINT UNSIGNED NOT NULL, grade INT NOT NULL DEFAULT 0,
  joined_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, INDEX idx_gang_member (gang_id,grade)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_gang_invites (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, gang_id BIGINT UNSIGNED NOT NULL,
  citizenid VARCHAR(32) NOT NULL, invited_by VARCHAR(32) NOT NULL,
  status ENUM('offen','angenommen','abgelehnt') NOT NULL DEFAULT 'offen',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, INDEX idx_gang_invite (citizenid,status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_gang_territories (
  territory_key VARCHAR(64) PRIMARY KEY, label VARCHAR(96) NOT NULL, city_key VARCHAR(32) NOT NULL DEFAULT 'eisenach',
  x DOUBLE NOT NULL, y DOUBLE NOT NULL, z DOUBLE NOT NULL, radius DECIMAL(8,2) NOT NULL DEFAULT 120,
  gang_id BIGINT UNSIGNED NULL, influence INT NOT NULL DEFAULT 0, updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_gang_territories (territory_key,label,city_key,x,y,z,radius) VALUES
 ('eisenach_bahnhof','Bahnhofsviertel Eisenach','eisenach',-1037,-2738,20,150),
 ('eisenach_markt','Marktplatz Eisenach','eisenach',-552,-190,38,130),
 ('eisenach_opel','Opel-Werk Umgebung','eisenach',1140,-2025,30,180),
 ('gotha_hauptmarkt','Hauptmarkt Gotha','gotha',1968,3748,32,140),
 ('gotha_bahnhof','Bahnhof Gotha','gotha',1748,3538,35,150),
 ('gotha_schloss','Schloss Friedenstein Umgebung','gotha',2445,3860,38,160)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius);

CREATE TABLE IF NOT EXISTS rp_gang_transactions (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, gang_id BIGINT UNSIGNED NOT NULL,
  citizenid VARCHAR(32) NOT NULL, amount DECIMAL(12,2) NOT NULL, reason VARCHAR(255) NOT NULL DEFAULT '',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, INDEX idx_gang_tx (gang_id,created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;


-- 7) KI-NPCs: lokale Haendler/Questgeber, Dialoge/Quests aus SQL
CREATE TABLE IF NOT EXISTS rp_npc_defs (
  npc_key VARCHAR(64) PRIMARY KEY, name VARCHAR(96) NOT NULL, model VARCHAR(64) NOT NULL DEFAULT 'a_m_m_business_01',
  role ENUM('haendler','questgeber','info','empfang') NOT NULL DEFAULT 'info',
  loc_key VARCHAR(64) NOT NULL DEFAULT '', x DOUBLE NOT NULL, y DOUBLE NOT NULL, z DOUBLE NOT NULL,
  heading DOUBLE NOT NULL DEFAULT 0, city_key VARCHAR(32) NOT NULL DEFAULT 'eisenach',
  greeting VARCHAR(255) NOT NULL DEFAULT '', active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_npc_defs (npc_key,name,model,role,loc_key,x,y,z,heading,city_key,greeting) VALUES
 ('npc_rathaus','Frau Berger (Rathaus)','a_f_m_business_02','empfang','rathaus',-552,-190,38.2,0,'eisenach','Guten Tag! Fraktionen, Firmen und Fragen zur Stadt gibt es hier.'),
 ('npc_bahnhof','Herr Klein (Bahnhof)','a_m_m_business_01','info','bahnhof',-1037,-2738,20,330,'eisenach','Willkommen in Eisenach! Bus, Taxi und Zug nach Gotha findest du hier.'),
 ('npc_haendler_markt','Markthaendlerin Lena','a_f_y_business_01','haendler','rathaus',-545,-185,38.2,90,'eisenach','Frische Ware aus der Region, schau dich um!'),
 ('npc_quest_wartburg','Wartburg-Fuehrer Jonas','a_m_y_business_01','questgeber','rathaus',-560,-195,38.2,180,'eisenach','Die Wartburg hat viele Geschichten. Hilfst du mir bei einer Aufgabe?'),
 ('npc_gotha_markt','Haendler am Hauptmarkt','a_m_m_business_01','haendler','gotha_hauptmarkt',1968,3748,32.2,0,'gotha','Willkommen in Gotha! Brauchst du etwas?'),
 ('npc_gotha_schloss','Schlossfuehrerin Mia','a_f_y_business_02','questgeber','gotha_schloss',2445,3860,38,220,'gotha','Schloss Friedenstein wartet. Ich haette eine Aufgabe fuer dich.')
ON DUPLICATE KEY UPDATE name=VALUES(name),model=VALUES(model),role=VALUES(role),loc_key=VALUES(loc_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),heading=VALUES(heading),city_key=VALUES(city_key),greeting=VALUES(greeting),active=1;

CREATE TABLE IF NOT EXISTS rp_npc_dialogs (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, npc_key VARCHAR(64) NOT NULL,
  keyword VARCHAR(64) NOT NULL DEFAULT '', answer TEXT NOT NULL, sort_order INT NOT NULL DEFAULT 0,
  INDEX idx_npc_dialog (npc_key,keyword)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT IGNORE INTO rp_npc_dialogs (npc_key,keyword,answer,sort_order) VALUES
 ('npc_rathaus','fraktion','Staatliche Fraktionen nur per /fraktion mit Bewerbung. Normale Jobs gibt es im Jobcenter.',1),
 ('npc_rathaus','firma','Eine Firma gruendest du am Rathaus. Kosten und Arten stehen in der Datenbank.',2),
 ('npc_bahnhof','gotha','Nach Gotha kommst du per Bus, Taxi oder Thueringerwaldbahn. /verbindung zeigt alles.',1),
 ('npc_bahnhof','job','Das Jobcenter ist dein erster Anlaufpunkt: /jobcenter.',2),
 ('npc_haendler_markt','angebot','Ich kaufe regionale Ware und verkaufe Alltagssachen. Preise stehen in SQL.',1),
 ('npc_quest_wartburg','quest','Nimm meine Quest an, dann zeige ich dir das Ziel auf der Karte.',1),
 ('npc_gotha_schloss','quest','Meine Quest fuehrt dich durch Gotha. Belohnung gibt es bei Abschluss.',1);

CREATE TABLE IF NOT EXISTS rp_npc_quests (
  quest_key VARCHAR(64) PRIMARY KEY, npc_key VARCHAR(64) NOT NULL, label VARCHAR(128) NOT NULL,
  description TEXT NOT NULL, target_loc_key VARCHAR(64) NOT NULL DEFAULT '',
  reward_money DECIMAL(12,2) NOT NULL DEFAULT 0, reward_item VARCHAR(64) NOT NULL DEFAULT '',
  reward_amount INT NOT NULL DEFAULT 0, cooldown_hours INT NOT NULL DEFAULT 24, active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_npc_quests (quest_key,npc_key,label,description,target_loc_key,reward_money,reward_item,reward_amount,cooldown_hours) VALUES
 ('wartburg_besuch','npc_quest_wartburg','Besuch die Wartburg','Fahre zur Wartburg und melde dich danach wieder bei Jonas.','rathaus',150,'andenken_wartburg',1,24),
 ('markt_lieferung','npc_haendler_markt','Lieferung zum Markt','Bring die Ware zum Marktplatz Eisenach und komm zurueck.','rathaus',90,'',0,12),
 ('friedenstein_besuch','npc_gotha_schloss','Besuch Schloss Friedenstein','Besuche Schloss Friedenstein und melde dich bei Mia zurueck.','gotha_schloss',150,'andenken_friedenstein',1,24),
 ('bahnhof_hilfe','npc_bahnhof','Hilfe am Bahnhof','Schau am Bahnhof Eisenach nach dem Rechten und berichte Herrn Klein.','bahnhof',60,'',0,8)
ON DUPLICATE KEY UPDATE npc_key=VALUES(npc_key),label=VALUES(label),description=VALUES(description),target_loc_key=VALUES(target_loc_key),reward_money=VALUES(reward_money),reward_item=VALUES(reward_item),reward_amount=VALUES(reward_amount),cooldown_hours=VALUES(cooldown_hours),active=1;

CREATE TABLE IF NOT EXISTS rp_npc_quest_progress (
  citizenid VARCHAR(32) NOT NULL, quest_key VARCHAR(64) NOT NULL,
  status ENUM('aktiv','fertig') NOT NULL DEFAULT 'aktiv', visited TINYINT(1) NOT NULL DEFAULT 0,
  started_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, finished_at TIMESTAMP NULL,
  PRIMARY KEY (citizenid,quest_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_npc_shop_items (
  npc_key VARCHAR(64) NOT NULL, item VARCHAR(64) NOT NULL,
  buy_price DECIMAL(12,2) NOT NULL DEFAULT 0, sell_price DECIMAL(12,2) NOT NULL DEFAULT 0,
  PRIMARY KEY (npc_key,item)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_npc_shop_items (npc_key,item,buy_price,sell_price) VALUES
 ('npc_haendler_markt','wasser',2,0),('npc_haendler_markt','broetchen',3,0),
 ('npc_haendler_markt','apfel',2,1),('npc_haendler_markt','fisch',0,12),
 ('npc_haendler_markt','gemuese',0,6),('npc_gotha_markt','wasser',2,0),
 ('npc_gotha_markt','kaffee',4,0),('npc_gotha_markt','holz',0,8)
ON DUPLICATE KEY UPDATE buy_price=VALUES(buy_price),sell_price=VALUES(sell_price);


-- Neue Items mit eigenen Bildern
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
 ('rechnung','Rechnung','Offene Rechnung. Bezahlen mit /rechnungen.','Dokumente',10,0,0,'images/rechnung.svg',1,1),
 ('gang_tuch','Gang-Tuch','Zeichen deiner Gang.','Alltag',100,50,0,'images/gang_tuch.svg',1,1),
 ('quest_marke','Quest-Marke','Marke eines Questgebers in Eisenach oder Gotha.','Sonstiges',50,0,0,'images/quest_marke.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),image=VALUES(image),active=1;


INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
 ('target_enabled','1','bool','ox_target-Interaktionen aktiv (Fallback [E]/Befehle bleibt)'),
 ('funk_requires_item','1','bool','Funk nur mit Funkgeraet-Item im Dienst'),
 ('gang_create_fee','10000','number','Gang gruenden Kosten in Euro'),
 ('gang_max_members','30','number','Maximale Gang-Mitglieder'),
 ('invoice_due_days','7','number','Rechnung Zahlungsziel Tage, danach Inkasso/Schulden'),
 ('invoice_max_amount','50000','number','Maximale Rechnung in Euro'),
 ('tuning_requires_mechanic','1','bool','Tuning nur durch Mechaniker im Dienst an Werkstatt'),
 ('npc_ai_enabled','0','bool','Optionale serverseitige KI-API fuer NPCs (Key nur serverseitig, nie im Client)'),
 ('npc_quest_distance','25','number','Quest-Ziel erreicht ab dieser Entfernung in Metern')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),value_type=VALUES(value_type),description=VALUES(description);


INSERT INTO rp_texts (text_key,title,body) VALUES
 ('hilfe_extras','Target, Funk, Gangs, NPCs','Interaktion per Auge/Alt (ox_target) oder [E] am Ort. Funk: /funk KANAL, /funk aus, /funkkanaele (nur im Dienst mit Funkgeraet). Rechnungen: /rechnungen, /rechnung zahlen ID; Polizei/Medic/Mechaniker: /rechnung stellen SPIELERID BETRAG GRUND. Tuning: /tuning KENNZEICHEN (Mechaniker), Schluessel: /schluessel geben|entziehen SPIELERID KENNZEICHEN. Gangs: /gang erstellen NAME, /gang einladen SPIELERID, /gang kasse einzahlen|auszahlen BETRAG, /gang gebiete. NPCs: /npc oder Auge am NPC, Quests /quests.'),
 ('hilfe_inventar','Inventar & Lager','Inventar auf F2 (ox_inventory). Lager: /lager am Haus, in der Firma, Gang-Lager /gang lager, Polizei-Asservaten nur Polizei im Dienst. Items und Bilder kommen aus rp_items.')
ON DUPLICATE KEY UPDATE title=VALUES(title),body=VALUES(body);



-- 8) E57-Sirene (NUR Feuerwehr) + Divera-24/7-Melder (Feuerwehr + Rettung)
CREATE TABLE IF NOT EXISTS rp_sirens (
  siren_key VARCHAR(64) PRIMARY KEY, label VARCHAR(128) NOT NULL, city_key VARCHAR(32) NOT NULL,
  x DOUBLE NOT NULL, y DOUBLE NOT NULL, z DOUBLE NOT NULL, radius DECIMAL(10,2) NOT NULL DEFAULT 2500,
  active TINYINT(1) NOT NULL DEFAULT 1, INDEX idx_siren_city (city_key, active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_sirens (siren_key,label,city_key,x,y,z,radius) VALUES
 ('e57_feuerwache_eisenach','E57 Feuerwache Eisenach','eisenach',1193,-1464,34.7,3000),
 ('e57_rathaus_eisenach','E57 Rathaus Eisenach','eisenach',-552,-190,38.2,3000),
 ('e57_wartburg','E57 Wartburg Eisenach','eisenach',-700,-250,80,3000),
 ('e57_hauptmarkt_gotha','E57 Hauptmarkt Gotha','gotha',1968,3748,32.2,3000),
 ('e57_schloss_gotha','E57 Schloss Friedenstein Gotha','gotha',2445,3860,38,3000),
 ('e57_bahnhof_gotha','E57 Bahnhof Gotha','gotha',1748,3538,35,3000)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),active=1;

CREATE TABLE IF NOT EXISTS rp_pager_alerts (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, dispatch_call_id BIGINT UNSIGNED NULL,
  faction ENUM('feuerwehr','rettung') NOT NULL, keyword VARCHAR(96) NOT NULL DEFAULT 'Einsatz',
  description VARCHAR(500) NOT NULL DEFAULT '', priority INT NOT NULL DEFAULT 2,
  city_key VARCHAR(32) NOT NULL DEFAULT 'eisenach', x DOUBLE NULL, y DOUBLE NULL, z DOUBLE NULL,
  siren TINYINT(1) NOT NULL DEFAULT 0, source VARCHAR(32) NOT NULL DEFAULT 'leitstelle',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, INDEX idx_pager_faction (faction, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_pager_responses (
  alert_id BIGINT UNSIGNED NOT NULL, citizenid VARCHAR(32) NOT NULL,
  response ENUM('komme','komme_nicht','spaeter') NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (alert_id,citizenid), INDEX idx_pager_resp (citizenid,created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_pager_readiness (
  citizenid VARCHAR(32) PRIMARY KEY, job VARCHAR(48) NOT NULL,
  ready TINYINT(1) NOT NULL DEFAULT 1, updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
 ('e57_enabled','1','bool','E57-Sirene nur Feuerwehr bei Alarm aktiv'),
 ('e57_duration_sec','60','number','E57-Sirene Dauer Sekunden pro Durchlauf'),
 ('e57_repeats','2','number','E57-Sirene Wiederholungen'),
 ('e57_volume','80','number','E57-Sirene Maximallautstaerke Prozent (Entfernung senkt sie)'),
 ('pager_enabled','1','bool','Divera-24/7-Melder Feuerwehr+Rettung aktiv'),
 ('pager_volume','90','number','Melder-Alarmton Lautstaerke Prozent')
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),value_type=VALUES(value_type),description=VALUES(description);

INSERT INTO rp_texts (text_key,title,body) VALUES
 ('hilfe_alarm','E57-Sirene & Divera-Melder','Feuerwehr-Alarm (Brand/technische Hilfe/112-Feuerwehr): E57-Sirene heult in der ganzen Stadt (Eisenach/Gotha), nur Feuerwehr. Rettungsdienst bekommt Melder, aber keine Sirene. Polizei bekommt Dispatch/Funk, keine Sirene. Melder wie Divera 24/7: /melder komme|nicht|spaeter, Bereitschaft /melder bereit an|aus, Status /melder status. Probealarm nur Feuerwehr-Leitung/Admin: /probealarm eisenach|gotha.')
ON DUPLICATE KEY UPDATE title=VALUES(title),body=VALUES(body);


INSERT INTO rp_migrations (`version`) VALUES ('11_fehlende_teile')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);

-- ============================================================
-- Stufe: 12_jobketten_handy_orte.sql
-- ============================================================

CREATE TABLE IF NOT EXISTS rp_job_chains (
  job VARCHAR(48) PRIMARY KEY, label VARCHAR(128) NOT NULL,
  shift_goal INT NOT NULL DEFAULT 3, shift_bonus DECIMAL(12,2) NOT NULL DEFAULT 200,
  rating_enabled TINYINT(1) NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_job_chain_steps (
  step_key VARCHAR(64) PRIMARY KEY, job VARCHAR(48) NOT NULL, sort_order INT NOT NULL,
  label VARCHAR(128) NOT NULL, loc_key VARCHAR(64) NOT NULL DEFAULT '',
  duration_sec INT NOT NULL DEFAULT 30, reward DECIMAL(12,2) NOT NULL DEFAULT 0,
  xp INT NOT NULL DEFAULT 10, min_grade INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
  UNIQUE KEY uq_chain_step (job,sort_order), INDEX idx_chain_job (job,active,sort_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_job_chain_progress (
  citizenid VARCHAR(32) NOT NULL, job VARCHAR(48) NOT NULL,
  current_step INT NOT NULL DEFAULT 1, chains_completed INT NOT NULL DEFAULT 0,
  shift_completed INT NOT NULL DEFAULT 0, shift_bonus_paid TINYINT(1) NOT NULL DEFAULT 0,
  step_started_at TIMESTAMP NULL, updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (citizenid,job)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_job_chain_log (
  id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(32) NOT NULL,
  job VARCHAR(48) NOT NULL, step_key VARCHAR(64) NOT NULL, reward DECIMAL(12,2) NOT NULL DEFAULT 0,
  rating INT NULL, created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_chain_log (citizenid,created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS rp_job_ratings (
  citizenid VARCHAR(32) NOT NULL, job VARCHAR(48) NOT NULL,
  rating_sum INT NOT NULL DEFAULT 0, rating_count INT NOT NULL DEFAULT 0,
  PRIMARY KEY (citizenid,job)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_job_chains (job,label,shift_goal,shift_bonus,rating_enabled) VALUES
('mechanic','Werkstatt-Kette: Diagnose bis Uebergabe',3,200,0),
('taxi','Taxi-Kette: Fahrgast mit Bewertung',3,200,1),
('bus','Bus-Linienplan Eisenach',3,200,0),
('paket','Paket-Tour Eisenach',3,200,0),
('muell','Muell-Route Eisenach',3,200,0),
('lieferant','Liefer-Kette Eisenach-Gotha',3,200,0),
('shop','Shop-Kette: Kasse und Regale',3,200,0),
('police','Polizei-Streife und Kontrolle',3,200,0),
('ambulance','Rettung: Behandlung und Transport',3,200,0),
('feuerwehr','Feuerwehr: Loeschen und Technik',3,200,0),
('presse','Presse-Kette: Recherche bis Artikel',3,200,0),
('makler','Makler-Kette: Besichtigung bis Vertrag',3,200,0),
('richter','Gericht-Kette: Akte bis Urteil',3,200,0)
ON DUPLICATE KEY UPDATE label=VALUES(label),shift_goal=VALUES(shift_goal),shift_bonus=VALUES(shift_bonus),rating_enabled=VALUES(rating_enabled),active=1;

INSERT INTO rp_job_chain_steps (step_key,job,sort_order,label,loc_key,duration_sec,reward,xp) VALUES
('mechanic_1','mechanic',1,'Fahrzeug annehmen','werkbank',20,25,10),
('mechanic_2','mechanic',2,'Diagnose stellen','werkbank',30,35,10),
('mechanic_3','mechanic',3,'Ersatzteile aus Lager holen','werkbank',20,20,10),
('mechanic_4','mechanic',4,'Reparatur ausfuehren','werkbank',45,60,10),
('mechanic_5','mechanic',5,'Probefahrt und Uebergabe','autohaus',30,40,10),
('taxi_1','taxi',1,'Fahrgast am Bahnhof abholen','bahnhof',20,20,10),
('taxi_2','taxi',2,'Fahrgast zum Rathaus fahren','rathaus',40,45,10),
('taxi_3','taxi',3,'Fahrgast zum Klinikum fahren','klinikum',40,45,10),
('taxi_4','taxi',4,'Abrechnung und Bewertung','bahnhof',15,25,10),
('bus_1','bus',1,'Linie starten Bahnhof','bahnhof',20,25,10),
('bus_2','bus',2,'Haltestelle Rathaus','rathaus',25,30,10),
('bus_3','bus',3,'Haltestelle Klinikum','klinikum',25,30,10),
('bus_4','bus',4,'Haltestelle Opel-Werk','opel_auslieferung',30,35,10),
('bus_5','bus',5,'Endstation Bahnhof','bahnhof',20,30,10),
('paket_1','paket',1,'Pakete im Depot laden','bahnhof',25,25,10),
('paket_2','paket',2,'Paket Rathaus zustellen','rathaus',30,35,10),
('paket_3','paket',3,'Paket Klinikum zustellen','klinikum',30,35,10),
('paket_4','paket',4,'Paket Handyladen zustellen','handyladen',25,30,10),
('paket_5','paket',5,'Tour im Depot abschliessen','bahnhof',15,25,10),
('muell_1','muell',1,'Route starten','bahnhof',20,25,10),
('muell_2','muell',2,'Tonnen Altstadt leeren','rathaus',35,40,10),
('muell_3','muell',3,'Tonnen Klinikum leeren','klinikum',35,40,10),
('muell_4','muell',4,'Tonnen Opel-Werk leeren','opel_auslieferung',35,45,10),
('muell_5','muell',5,'Fahrzeug abstellen','bahnhof',15,25,10),
('lieferant_1','lieferant',1,'Ware laden','opel_auslieferung',25,30,10),
('lieferant_2','lieferant',2,'Lieferung Rathaus Eisenach','rathaus',35,40,10),
('lieferant_3','lieferant',3,'Lieferung Hauptmarkt Gotha','gotha_hauptmarkt',50,70,10),
('lieferant_4','lieferant',4,'Lieferschein abgeben','bahnhof',15,25,10),
('shop_1','shop',1,'Kasse oeffnen','handyladen',20,25,10),
('shop_2','shop',2,'Regale auffuellen','handyladen',35,35,10),
('shop_3','shop',3,'Kunden bedienen','handyladen',35,40,10),
('shop_4','shop',4,'Kasse abrechnen','handyladen',20,30,10),
('police_1','police',1,'Streife Bahnhof Eisenach','bahnhof',30,35,10),
('police_2','police',2,'Verkehrskontrolle Rathaus','rathaus',35,45,10),
('police_3','police',3,'Streife Klinikum','klinikum',30,35,10),
('police_4','police',4,'Bericht auf der Wache','polizei',20,30,10),
('ambulance_1','ambulance',1,'Patient am Bahnhof versorgen','bahnhof',35,45,10),
('ambulance_2','ambulance',2,'Transport ins Klinikum','klinikum',40,50,10),
('ambulance_3','ambulance',3,'Uebergabe im Klinikum','klinikum',20,30,10),
('ambulance_4','ambulance',4,'Fahrzeug desinfizieren','klinikum',25,30,10),
('feuerwehr_1','feuerwehr',1,'Einsatzort Rathaus anfahren','rathaus',30,40,10),
('feuerwehr_2','feuerwehr',2,'Brand loeschen','rathaus',45,60,10),
('feuerwehr_3','feuerwehr',3,'Technische Hilfe leisten','bahnhof',40,50,10),
('feuerwehr_4','feuerwehr',4,'Geraete auf der Wache reinigen','klinikum',25,35,10),
('presse_1','presse',1,'Recherche am Rathaus','rathaus',30,35,10),
('presse_2','presse',2,'Interview am Bahnhof','bahnhof',30,40,10),
('presse_3','presse',3,'Artikel schreiben','rathaus',35,50,10),
('makler_1','makler',1,'Objekt besichtigen','rathaus',30,40,10),
('makler_2','makler',2,'Kunden beraten','makler',30,45,10),
('makler_3','makler',3,'Vertrag vorbereiten','makler',25,50,10),
('richter_1','richter',1,'Akte lesen','rathaus',30,45,10),
('richter_2','richter',2,'Verhandlung leiten','rathaus',45,70,10),
('richter_3','richter',3,'Urteil verkuenden','rathaus',20,50,10)
ON DUPLICATE KEY UPDATE label=VALUES(label),loc_key=VALUES(loc_key),duration_sec=VALUES(duration_sec),reward=VALUES(reward),xp=VALUES(xp),active=1;


-- Handy-Apps-Katalog (Anrufe/SMS/Bank/Kleinanzeigen/News/Jobs/Divera)
CREATE TABLE IF NOT EXISTS rp_phone_apps (
  app_key VARCHAR(48) PRIMARY KEY, label VARCHAR(96) NOT NULL, icon VARCHAR(64) NOT NULL DEFAULT '',
  command_hint VARCHAR(80) NOT NULL DEFAULT '', sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
 ('anrufe','Anrufe','fa-solid fa-phone','/anrufe',1),('sms','SMS','fa-solid fa-message','/sms',2),
 ('bank','Sparkasse / Bank','fa-solid fa-building-columns','/bankmenu',3),
 ('kleinanzeigen','Kleinanzeigen','fa-solid fa-tags','/kleinanzeigen',4),
 ('news','Stadtnachrichten','fa-solid fa-newspaper','/news',5),
 ('jobs','Jobangebote','fa-solid fa-briefcase','/auftrag',6),
 ('divera','Divera Melder','fa-solid fa-bell','/melder status',7),
 ('wetter','Wetter','fa-solid fa-cloud-sun','/wetter',8)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;


-- Neue Orte: Waltershausen, Bad Salzungen, Ruhla, Wutha-Farnroda
INSERT INTO rp_cities (city_key,name,description,center_x,center_y,center_z,radius,is_capital,sort_order) VALUES
 ('waltershausen','Waltershausen','Stadt zwischen Eisenach und Gotha, thematisch auf der GTA-Karte platziert.',1700,3200,35,700,0,3),
 ('bad_salzungen','Bad Salzungen','Kurstadt westlich von Eisenach, thematisch auf der GTA-Karte platziert.',-1800,-500,30,800,0,4),
 ('ruhla','Ruhla','Dorf im Thueringer Wald bei Eisenach, thematisch platziert.',-1200,800,60,600,0,5),
 ('wutha_farnroda','Wutha-Farnroda','Dorf bei Eisenach, thematisch platziert.',-900,-600,35,600,0,6)
ON DUPLICATE KEY UPDATE name=VALUES(name),description=VALUES(description),center_x=VALUES(center_x),center_y=VALUES(center_y),center_z=VALUES(center_z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;

INSERT INTO rp_locations (loc_key,category,name,ref_id,x,y,z,heading,sprite,color,city_key) VALUES
 ('waltershausen_rathaus','place','Rathaus Waltershausen','',1700,3200,35,0,419,2,'waltershausen'),
 ('waltershausen_bahnhof','place','Bahnhof Waltershausen','',1650,3150,35,0,357,5,'waltershausen'),
 ('waltershausen_shop','shop','Shop Waltershausen','',1750,3250,35,0,52,2,'waltershausen'),
 ('bad_salzungen_rathaus','place','Rathaus Bad Salzungen','',-1800,-500,30,0,419,2,'bad_salzungen'),
 ('bad_salzungen_bahnhof','place','Bahnhof Bad Salzungen','',-1850,-550,30,0,357,5,'bad_salzungen'),
 ('bad_salzungen_klinik','place','Klinik Bad Salzungen','',-1750,-450,30,0,61,1,'bad_salzungen'),
 ('ruhla_rathaus','place','Rathaus Ruhla','',-1200,800,60,0,419,2,'ruhla'),
 ('ruhla_shop','shop','Dorfladen Ruhla','',-1150,850,60,0,52,2,'ruhla'),
 ('wutha_rathaus','place','Rathaus Wutha-Farnroda','',-900,-600,35,0,419,2,'wutha_farnroda'),
 ('wutha_bahnhof','place','Bahnhof Wutha-Farnroda','',-950,-650,35,0,357,5,'wutha_farnroda')
ON DUPLICATE KEY UPDATE category=VALUES(category),name=VALUES(name),x=VALUES(x),y=VALUES(y),z=VALUES(z),city_key=VALUES(city_key),active=1;

INSERT INTO rp_city_services (city_key,agency,label,loc_key,description) VALUES
 ('waltershausen','police','Polizei Waltershausen (Aussenstelle)','waltershausen_rathaus','Notrufe 110 Waltershausen'),
 ('waltershausen','rettung','Rettung Waltershausen','waltershausen_rathaus','Notrufe 112 Waltershausen'),
 ('bad_salzungen','police','Polizei Bad Salzungen (Aussenstelle)','bad_salzungen_rathaus','Notrufe 110 Bad Salzungen'),
 ('bad_salzungen','rettung','Klinik Bad Salzungen / Rettung','bad_salzungen_klinik','Notrufe 112 Bad Salzungen'),
 ('ruhla','police','Polizei Ruhla (Aussenstelle)','ruhla_rathaus','Notrufe 110 Ruhla'),
 ('ruhla','rettung','Rettung Ruhla','ruhla_rathaus','Notrufe 112 Ruhla'),
 ('wutha_farnroda','police','Polizei Wutha-Farnroda (Aussenstelle)','wutha_rathaus','Notrufe 110 Wutha-Farnroda'),
 ('wutha_farnroda','rettung','Rettung Wutha-Farnroda','wutha_rathaus','Notrufe 112 Wutha-Farnroda')
ON DUPLICATE KEY UPDATE label=VALUES(label),loc_key=VALUES(loc_key),description=VALUES(description);

INSERT INTO rp_transport_routes (route_key,label,transport_type,from_city,to_city,from_loc,to_loc,price,duration_sec,driver_job) VALUES
 ('bus_eisenach_waltershausen','Bus Eisenach -> Waltershausen','bus','eisenach','waltershausen','bahnhof','waltershausen_bahnhof',8,60,'bus'),
 ('bus_waltershausen_gotha','Bus Waltershausen -> Gotha','bus','waltershausen','gotha','waltershausen_bahnhof','gotha_bahnhof',8,60,'bus'),
 ('bus_eisenach_salzungen','Bus Eisenach -> Bad Salzungen','bus','eisenach','bad_salzungen','bahnhof','bad_salzungen_bahnhof',10,75,'bus'),
 ('bus_eisenach_ruhla','Bus Eisenach -> Ruhla','bus','eisenach','ruhla','bahnhof','ruhla_rathaus',6,45,'bus'),
 ('bus_eisenach_wutha','Bus Eisenach -> Wutha-Farnroda','bus','eisenach','wutha_farnroda','bahnhof','wutha_bahnhof',5,40,'bus')
ON DUPLICATE KEY UPDATE label=VALUES(label),price=VALUES(price),duration_sec=VALUES(duration_sec),active=1;

INSERT INTO rp_houses (address,district,price,rooms,garage,x,y,z,monthly_costs) VALUES
('Hauptstrasse 1, Waltershausen','Waltershausen',272000,3,1,1735,3080,35,326.4),
('Hauptstrasse 2, Waltershausen','Waltershausen',284000,4,0,1770,3080,35,340.8),
('Hauptstrasse 3, Waltershausen','Waltershausen',296000,5,1,1805,3080,35,355.2),
('Hauptstrasse 4, Waltershausen','Waltershausen',308000,2,0,1840,3080,35,369.6),
('Hauptstrasse 5, Waltershausen','Waltershausen',320000,3,1,1875,3080,35,384.0),
('Hauptstrasse 6, Waltershausen','Waltershausen',332000,4,0,1910,3080,35,398.4),
('Hauptstrasse 7, Waltershausen','Waltershausen',344000,5,1,1945,3080,35,412.8),
('Hauptstrasse 8, Waltershausen','Waltershausen',356000,2,0,1980,3080,35,427.2),
('Hauptstrasse 1, Bad Salzungen','Bad Salzungen',312000,3,1,-1765,-620,30,374.4),
('Hauptstrasse 2, Bad Salzungen','Bad Salzungen',324000,4,0,-1730,-620,30,388.8),
('Hauptstrasse 3, Bad Salzungen','Bad Salzungen',336000,5,1,-1695,-620,30,403.2),
('Hauptstrasse 4, Bad Salzungen','Bad Salzungen',348000,2,0,-1660,-620,30,417.6),
('Hauptstrasse 5, Bad Salzungen','Bad Salzungen',360000,3,1,-1625,-620,30,432.0),
('Hauptstrasse 6, Bad Salzungen','Bad Salzungen',372000,4,0,-1590,-620,30,446.4),
('Hauptstrasse 7, Bad Salzungen','Bad Salzungen',384000,5,1,-1555,-620,30,460.8),
('Hauptstrasse 8, Bad Salzungen','Bad Salzungen',396000,2,0,-1520,-620,30,475.2),
('Hauptstrasse 1, Ruhla','Ruhla',192000,3,1,-1165,680,60,230.4),
('Hauptstrasse 2, Ruhla','Ruhla',204000,4,0,-1130,680,60,244.8),
('Hauptstrasse 3, Ruhla','Ruhla',216000,5,1,-1095,680,60,259.2),
('Hauptstrasse 4, Ruhla','Ruhla',228000,2,0,-1060,680,60,273.6),
('Hauptstrasse 5, Ruhla','Ruhla',240000,3,1,-1025,680,60,288.0),
('Hauptstrasse 6, Ruhla','Ruhla',252000,4,0,-990,680,60,302.4),
('Hauptstrasse 7, Ruhla','Ruhla',264000,5,1,-955,680,60,316.8),
('Hauptstrasse 8, Ruhla','Ruhla',276000,2,0,-920,680,60,331.2),
('Hauptstrasse 1, Wutha-Farnroda','Wutha-Farnroda',212000,3,1,-865,-720,35,254.4),
('Hauptstrasse 2, Wutha-Farnroda','Wutha-Farnroda',224000,4,0,-830,-720,35,268.8),
('Hauptstrasse 3, Wutha-Farnroda','Wutha-Farnroda',236000,5,1,-795,-720,35,283.2),
('Hauptstrasse 4, Wutha-Farnroda','Wutha-Farnroda',248000,2,0,-760,-720,35,297.6),
('Hauptstrasse 5, Wutha-Farnroda','Wutha-Farnroda',260000,3,1,-725,-720,35,312.0),
('Hauptstrasse 6, Wutha-Farnroda','Wutha-Farnroda',272000,4,0,-690,-720,35,326.4),
('Hauptstrasse 7, Wutha-Farnroda','Wutha-Farnroda',284000,5,1,-655,-720,35,340.8),
('Hauptstrasse 8, Wutha-Farnroda','Wutha-Farnroda',296000,2,0,-620,-720,35,355.2)
ON DUPLICATE KEY UPDATE price=VALUES(price),rooms=VALUES(rooms),garage=VALUES(garage),x=VALUES(x),y=VALUES(y),z=VALUES(z),monthly_costs=VALUES(monthly_costs);


INSERT INTO rp_texts (text_key,title,body) VALUES
 ('hilfe_kette','Job-Ketten','Jeder Job hat eine Kette wie das Opel-Werk: /kette zeigt den naechsten Schritt mit Wegpunkt, am Ort /kette fertig (Dauer und Belohnung aus SQL). 3 Ketten pro Schicht geben Schichtbonus. Taxi-Fahrgaeste geben Sterne-Bewertung.'),
 ('hilfe_handyapps','Handy-Apps','/handyapps oeffnet alle Apps: Anrufe, SMS, Bank, Kleinanzeigen, Stadtnachrichten, Jobangebote, Divera-Melder und Wetter - mit aktuellen Daten aus SQL.')
ON DUPLICATE KEY UPDATE title=VALUES(title),body=VALUES(body);

INSERT INTO rp_migrations (`version`) VALUES ('12_jobketten_handy_orte')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);

-- ============================================================
-- Stufe: 13_struktur_ordner.sql
-- ============================================================
-- Eisenach RP v10: Struktur-Registry (eigene Ordner, alles eingetragen)
-- Jede Resource steht hier mit Kategorie, Ordner und Start-Reihenfolge.
-- Start selbst: config/custom.cfg (ensure in dieser Reihenfolge).
CREATE TABLE IF NOT EXISTS rp_resource_registry (
  category VARCHAR(32) NOT NULL,
  name VARCHAR(48) NOT NULL,
  path VARCHAR(128) NOT NULL,
  start_order INT NOT NULL,
  PRIMARY KEY (name), INDEX idx_registry_order (start_order)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

INSERT INTO rp_resource_registry (category,name,path,start_order) VALUES
 ('core','loadscreen','resources/[core]/loadscreen',1),
 ('core','datenbank','resources/[core]/datenbank',2),
 ('core','items','resources/[core]/items',3),
 ('core','core','resources/[core]/core',4),
 ('spieler','hud','resources/[spieler]/hud',5),
 ('spieler','inventar','resources/[spieler]/inventar',6),
 ('spieler','charakter','resources/[spieler]/charakter',7),
 ('spieler','handy','resources/[spieler]/handy',8),
 ('wirtschaft','bank','resources/[wirtschaft]/bank',9),
 ('jobs','jobcenter','resources/[jobs]/jobcenter',10),
 ('jobs','opel','resources/[jobs]/opel',11),
 ('jobs','werkstatt','resources/[jobs]/werkstatt',12),
 ('jobs','taxi','resources/[jobs]/taxi',13),
 ('jobs','bus','resources/[jobs]/bus',14),
 ('jobs','muell','resources/[jobs]/muell',15),
 ('jobs','paket','resources/[jobs]/paket',16),
 ('jobs','lieferung','resources/[jobs]/lieferung',17),
 ('jobs','shop','resources/[jobs]/shop',18),
 ('fraktionen','polizei','resources/[fraktionen]/polizei',19),
 ('fraktionen','feuerwehr','resources/[fraktionen]/feuerwehr',20),
 ('fraktionen','rettungsdienst','resources/[fraktionen]/rettungsdienst',21),
 ('fraktionen','gericht','resources/[fraktionen]/gericht',22),
 ('fraktionen','presse','resources/[fraktionen]/presse',23),
 ('fraktionen','makler','resources/[fraktionen]/makler',24),
 ('fahrzeuge','fahrzeuge','resources/[fahrzeuge]/fahrzeuge',25),
 ('immobilien','haeuser','resources/[immobilien]/haeuser',26),
 ('wirtschaft','firmen','resources/[wirtschaft]/firmen',27),
 ('wirtschaft','markt','resources/[wirtschaft]/markt',28),
 ('crime','aktivitaeten','resources/[crime]/aktivitaeten',29),
 ('crime','gangs','resources/[crime]/gangs',30),
 ('core','stadt','resources/[core]/stadt',31),
 ('core','admin','resources/[core]/admin',32)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);

INSERT INTO rp_migrations (`version`) VALUES ('13_struktur_ordner') ON DUPLICATE KEY UPDATE version=VALUES(version);

-- ============================================================
-- Abschluss v11: eine SQL-Datei
-- ============================================================
INSERT INTO rp_migrations (`version`) VALUES ('14_eine_sql_komplett')
ON DUPLICATE KEY UPDATE version=VALUES(version);

-- ============================================================
-- v12: GitHub-Cleanup, TODO, Mapping, Animationen
-- ============================================================
CREATE TABLE IF NOT EXISTS `rp_map_props` (
    `prop_key` VARCHAR(64) NOT NULL, `model` VARCHAR(96) NOT NULL, `category` VARCHAR(32) NOT NULL DEFAULT 'stadt',
    `x` DOUBLE NOT NULL, `y` DOUBLE NOT NULL, `z` DOUBLE NOT NULL, `heading` DOUBLE NOT NULL DEFAULT 0,
    `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`prop_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_map_interiors` (
    `interior_key` VARCHAR(64) NOT NULL, `name` VARCHAR(128) NOT NULL,
    `x` DOUBLE NOT NULL, `y` DOUBLE NOT NULL, `z` DOUBLE NOT NULL, `heading` DOUBLE NOT NULL DEFAULT 0,
    `ix` DOUBLE NOT NULL, `iy` DOUBLE NOT NULL, `iz` DOUBLE NOT NULL, `iheading` DOUBLE NOT NULL DEFAULT 0,
    `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`interior_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_animations` (
    `emote_key` VARCHAR(64) NOT NULL, `name` VARCHAR(96) NOT NULL, `category` VARCHAR(32) NOT NULL DEFAULT 'neutral',
    `dict` VARCHAR(128) NOT NULL, `clip` VARCHAR(96) NOT NULL, `duration_ms` INT NOT NULL DEFAULT -1,
    `prop_model` VARCHAR(96) NOT NULL DEFAULT '', `prop_bone` INT NOT NULL DEFAULT 28422,
    `loop` TINYINT(1) NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`emote_key`), KEY `idx_anim_cat` (`category`,`active`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO rp_map_props (prop_key, model, category, x, y, z, heading) VALUES
('rathaus_schild','prop_sign_road_01a','stadt',-542.0,-208.0,38.0,0),
('polizei_schild','prop_sign_road_01a','polizei',-449.0,-981.0,30.0,90),
('feuerwehr_e57','prop_air_conelight','feuerwehr',-634.0,-121.0,39.0,0),
('klinikum_schild','prop_sign_road_01a','rettung',-247.0,6331.0,32.0,180),
('bahnhof_schild','prop_sign_road_01a','stadt',-1034.0,-2736.0,20.0,0),
('opel_schild','prop_sign_road_01a','opel',-354.0,-134.0,39.0,0),
('wartburg_schild','prop_sign_road_01a','stadt',-75.0,800.0,240.0,0),
('gotha_schild','prop_sign_road_01a','gotha',1400.0,-1000.0,60.0,0),
('weihnachtsmarkt_bude1','prop_gazebo_01','weihnachtsmarkt',-540.0,-200.0,38.0,45),
('weihnachtsmarkt_bude2','prop_gazebo_01','weihnachtsmarkt',-530.0,-195.0,38.0,-45),
('weihnachtsmarkt_baum','prop_xmas_tree_int','weihnachtsmarkt',-535.0,-198.0,38.0,0)
ON DUPLICATE KEY UPDATE model=VALUES(model),x=VALUES(x),y=VALUES(y),z=VALUES(z),heading=VALUES(heading);

INSERT INTO rp_map_interiors (interior_key, name, x, y, z, heading, ix, iy, iz, iheading) VALUES
('rathaus','Rathaus Eisenach',-542.0,-208.0,38.0,0,-545.0,-208.0,38.0,180),
('polizei','Polizei Eisenach',-449.0,-981.0,30.0,90,-449.0,-978.0,30.0,270),
('feuerwehr','Feuerwehr Eisenach',-634.0,-121.0,39.0,0,-634.0,-118.0,39.0,180),
('klinikum','St. Georg Klinikum',-247.0,6331.0,32.0,180,-247.0,6328.0,32.0,0),
('bahnhof','Bahnhof Eisenach',-1034.0,-2736.0,20.0,0,-1034.0,-2733.0,20.0,180),
('opel','Opel-Werk Eisenach',-354.0,-134.0,39.0,0,-354.0,-131.0,39.0,180)
ON DUPLICATE KEY UPDATE name=VALUES(name),x=VALUES(x),y=VALUES(y),z=VALUES(z),ix=VALUES(ix),iy=VALUES(iy),iz=VALUES(iz);

INSERT INTO rp_animations (emote_key, name, category, dict, clip, duration_ms, prop_model, prop_bone, loop) VALUES
('salutieren','Salutieren','polizei','mp_player_int_uppersalute','mp_player_int_salute',3000,'',28422,0),
('funk','Funkgeraet sprechen','polizei','random@arrests','generic_radio_chatter',-1,'prop_cs_hand_radio',28422,1),
('notizbuch','Notizbuch schreiben','polizei','missheistdockssetup1clipboard@base','base',-1,'p_amb_clipboard_01',36029,1),
('schlauch','Schlauch halten','feuerwehr','amb@world_human_stand_fire@male@idle_a','idle_a',-1,'',28422,1),
('melder','Melder pruefen','feuerwehr','cellphone@','cellphone_text_read_base',-1,'prop_cs_hand_radio',28422,1),
('erste_hilfe','Erste Hilfe leisten','rettung','amb@medic@standing@kneel@base','base',-1,'',28422,1),
('trage','Trage schieben','rettung','amb@world_human_janitor@male@idle_a','idle_a',-1,'',28422,1),
('schrauben','Schrauben / montieren','opel','amb@world_human_hammering@male@base','base',-1,'prop_tool_wrench',28422,1),
('schweissen','Schweissen','opel','amb@world_human_welding@male@base','base',-1,'',28422,1),
('handy','Handy schauen','handy','cellphone@','cellphone_text_read_base',-1,'prop_amb_phone',28422,1),
('telefonieren','Telefonieren','handy','cellphone@','cellphone_call_listen_base',-1,'prop_amb_phone',28422,1),
('geld_zaehlen','Geld zaehlen','bank','amb@world_human_stand_mobile@male@text@base','base',-1,'prop_cash_pile_01',28422,1),
('haende_hoch','Haende hoch','crime','missminuteman_1ig_2','handsup_base',-1,'',28422,1),
('maske','Maske aufsetzen','crime','mp_masks@standard_car@ds@','put_on_mask',1500,'',28422,0),
('winken','Winken','neutral','friends@frj@ig_1','wave_c',3000,'',28422,0),
('sitzen','Sitzen','neutral','amb@world_human_picnic@male@base','base',-1,'',28422,1),
('kaffee','Kaffee trinken','neutral','amb@world_human_drinking@coffee@male@idle_a','idle_a',-1,'prop_amb_coffeecup_01',28422,1),
('klatschen','Klatschen','neutral','amb@world_human_cheering@male_a','base',-1,'',28422,1)
ON DUPLICATE KEY UPDATE name=VALUES(name),dict=VALUES(dict),clip=VALUES(clip),duration_ms=VALUES(duration_ms),prop_model=VALUES(prop_model),loop=VALUES(loop);

INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('maps','eisenach_maps','resources/[maps]/eisenach_maps',33),
('spieler','animationen','resources/[spieler]/animationen',34)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);

INSERT INTO rp_migrations (`version`) VALUES ('15_cleanup_todo_mapping_animationen')
ON DUPLICATE KEY UPDATE version=VALUES(version);

-- v12 Menues: dunkles Blau-Schwarz + Orange, eigenstaendig, Punkte/Farben in SQL
CREATE TABLE IF NOT EXISTS `rp_menu_items` (
    `menu_key` VARCHAR(64) NOT NULL, `category` VARCHAR(32) NOT NULL, `title` VARCHAR(96) NOT NULL,
    `subtitle` VARCHAR(160) NOT NULL DEFAULT '', `icon` VARCHAR(8) NOT NULL DEFAULT 'E',
    `command` VARCHAR(96) NOT NULL DEFAULT '', `sort_order` INT NOT NULL DEFAULT 0,
    `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`menu_key`), KEY `idx_menu_cat` (`category`,`active`,`sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_menu_theme` (
    `setting_key` VARCHAR(32) NOT NULL, `setting_value` VARCHAR(32) NOT NULL, PRIMARY KEY (`setting_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_menu_theme (setting_key, setting_value) VALUES
('bg','#0B0F1A'),('bg2','#141A2B'),('card','#16202E'),('orange','#E85D04'),('orange2','#F97316'),('muted','#9FB0C3')
ON DUPLICATE KEY UPDATE setting_value=VALUES(setting_value);
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('haupt_charakter','haupt','Charakter','Profil, Ausweis, Schufa','C','charakter',1),
('haupt_inventar','haupt','Inventar','Items mit Bildern','I','inventar',2),
('haupt_handy','haupt','Handy','Anrufe, SMS, Apps','H','handyapps',3),
('haupt_karte','haupt','Stadt','Eisenach, Gotha, Orte','S','stadt',4),
('job_jobcenter','job','Jobcenter','Jobs direkt annehmen','J','jobcenter',1),
('job_dienst','job','Dienst','Dienst starten/beenden','D','dienst',2),
('job_kette','job','Arbeitskette','Naechste Station','A','kette',3),
('fraktion_bewerben','fraktion','Fraktion','Bewerbung und Leitung','F','fraktion',1),
('fraktion_leitstelle','fraktion','Leitstelle','110 / 112 Einsaetze','L','leitstelle',2),
('fraktion_melder','fraktion','Divera Melder','Bereitschaft und Rueckmeldung','M','melder',3),
('handy_apps','handy','Handy-Apps','Bank, Nachrichten, Divera','H','handyapps',1),
('handy_sim','handy','SIM und Anbieter','Prepaid oder Vertrag','S','sim',2),
('bank_konto','bank','Konto','EC, PayPal, Klarna','B','bankmenu',1),
('bank_schufa','bank','Schulden und Schufa','Score und Kredite','S','schufa',2),
('haus_liste','haus','Haeuser','120 Haeuser, alle kaufbar','H','haeuserliste',1),
('haus_kauf','haus','Hauskauf','An jedem Wohnhaus','K','hauskauf',2),
('fahrzeug_menu','fahrzeug','Fahrzeug','Schluessel, Garage, Tuning','F','fahrzeugmenu',1),
('admin_menu','admin','Admin','Spieler, Reports, Rollen','A','adminmenu',1),
('emotes_menu','emotes','Animationen','Emotes und Props','E','emote',1),
('inventar_items','inventar','Items','Alle Items mit Bildern','I','items',1)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order);
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('spieler','menues','resources/[spieler]/menues',35)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('16_menues_design')
ON DUPLICATE KEY UPDATE version=VALUES(version);

-- v12 KI-Assistent Registry
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('core','ki_assistent','resources/[core]/ki_assistent',36)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('17_ki_assistent')
ON DUPLICATE KEY UPDATE version=VALUES(version);

-- v13 Mining-Job (fiktiv, nur Spielgeld) + Einreise + Handy-Notizblock
-- WICHTIG: Wartburg-Coin ist eine fiktive Spielwaehrung. Kein echtes
-- Bitcoin/Krypto, kein Mining auf Spieler-PCs, keine echte Auszahlung.
CREATE TABLE IF NOT EXISTS `rp_mining_rigs` (
    `rig_key` VARCHAR(48) NOT NULL, `label` VARCHAR(96) NOT NULL,
    `price` DECIMAL(12,2) NOT NULL DEFAULT 0, `coins_per_hour` DECIMAL(10,2) NOT NULL DEFAULT 0,
    `power_cost_hour` DECIMAL(10,2) NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`rig_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_mining_player_rigs` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL,
    `rig_key` VARCHAR(48) NOT NULL, `condition_pct` DECIMAL(5,2) NOT NULL DEFAULT 100,
    `running` TINYINT(1) NOT NULL DEFAULT 0, `overclock` TINYINT(1) NOT NULL DEFAULT 0,
    `last_tick` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), UNIQUE KEY `uq_mining_rig` (`citizenid`,`rig_key`),
    KEY `idx_mining_running` (`running`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_mining_wallets` (
    `citizenid` VARCHAR(32) NOT NULL, `coins` DECIMAL(14,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_mining_log` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL,
    `action` VARCHAR(32) NOT NULL, `coins` DECIMAL(14,2) NOT NULL DEFAULT 0,
    `euro` DECIMAL(14,2) NOT NULL DEFAULT 0, `note` VARCHAR(128) NOT NULL DEFAULT '',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_mining_log` (`citizenid`,`action`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_einreise_applications` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL,
    `license` VARCHAR(128) NULL, `text` TEXT NOT NULL,
    `status` VARCHAR(24) NOT NULL DEFAULT 'offen', `decided_by` VARCHAR(32) NULL,
    `decided_at` TIMESTAMP NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_einreise_status` (`status`,`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_phone_notes` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL,
    `text` VARCHAR(500) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_phone_notes` (`citizenid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_mining_rigs (rig_key,label,price,coins_per_hour,power_cost_hour) VALUES
('rig_klein','Mining-Anlage Klein',2500,2.00,1.50),
('rig_mittel','Mining-Anlage Mittel',9000,6.00,4.00),
('rig_gross','Mining-Anlage Gross',25000,16.00,10.00)
ON DUPLICATE KEY UPDATE label=VALUES(label),price=VALUES(price),coins_per_hour=VALUES(coins_per_hour),power_cost_hour=VALUES(power_cost_hour),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('mining_coin_rate_euro','2.5','number','Wartburg-Coin Kurs in Spielgeld-Euro (fiktiv)'),
('mining_daily_sell_limit_euro','500','number','Tageslimit Coin-Verkauf in Spielgeld-Euro'),
('mining_maintenance_cost','75','number','Mining Wartung Kosten Spielgeld'),
('mining_condition_decay_hour','2','number','Mining Verschleiss Prozent pro Stunde'),
('mining_overclock_factor','1.5','number','Mining Uebertaktung Faktor Ertrag/Strom'),
('mining_duty_bonus','1.25','number','Mining Bonus im Dienst als Mining-Job')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES
('mining','Mining Eisenach (Spielgeld)','civil',0,1200.0,-1800.0,30.0)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=190,
 `description`='Fiktives Mining mit Wartburg-Coin, nur Spielgeld. Kein echtes Krypto.' WHERE `name`='mining';
INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES
('mining',0,'Mining-Helfer',14.00,0),('mining',1,'Anlagen-Techniker',19.00,0),
('mining',2,'Mining-Meister',25.00,0),('mining',3,'Mining-Leiter',32.00,1)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);
INSERT INTO rp_locations (loc_key,category,name,ref_id,x,y,z,heading,sprite,color) VALUES
('mining_eisenach','job','Mining Eisenach (Spielgeld)','mining',1200.0,-1800.0,30.0,0,459,47)
ON DUPLICATE KEY UPDATE category=VALUES(category),name=VALUES(name),ref_id=VALUES(ref_id),x=VALUES(x),y=VALUES(y),z=VALUES(z),sprite=VALUES(sprite),color=VALUES(color),active=1;
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('mining_anlage','Mining-Anlage','Fiktive Anlage fuer Wartburg-Coin, nur Spielgeld.','job',5000,2500,1000,'mining_anlage.svg',0,1),
('wartburg_coin','Wartburg-Coin','Fiktive Spielwaehrung von Eisenach RP, kein echtes Krypto.','job',10,3,2,'wartburg_coin.svg',1,1),
('notizbuch_handy','Notizbuch','Handy-Notizbuch, oeffnen mit /notizblock.','spieler',100,15,5,'notizbuch_handy.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('notizblock','Notizblock','fa-solid fa-note-sticky','/notizblock',9),
('mining','Mining (Spielgeld)','fa-solid fa-coins','/mining',10)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('job_mining','job','Mining','Wartburg-Coin, nur Spielgeld','M','mining',4),
('haupt_einreise','haupt','Einreise','Whitelist-Bewerbung','E','einreise',5),
('handy_notizblock','handy','Notizblock','Eigene Handy-Notizen','N','notizblock',3)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order);
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('jobs','mining','resources/[jobs]/mining',37),
('core','einreise','resources/[core]/einreise',38)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('18_mining_einreise_notizblock')
ON DUPLICATE KEY UPDATE version=VALUES(version);

-- v14 Polizei Plus: Leitstelle 110, MDT-Akten, Kontrolle, Festnahme,
-- Beweiskette/Asservaten, Stadt-Kameras, Verfolgung, Streife, Panikknopf.
CREATE TABLE IF NOT EXISTS `rp_police_controls` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `officer_citizenid` VARCHAR(32) NOT NULL, `subject_citizenid` VARCHAR(32) NOT NULL,
    `reason` VARCHAR(255) NOT NULL DEFAULT '', `result` VARCHAR(255) NOT NULL DEFAULT '',
    `x` FLOAT NOT NULL DEFAULT 0, `y` FLOAT NOT NULL DEFAULT 0, `z` FLOAT NOT NULL DEFAULT 0,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_control_subject` (`subject_citizenid`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_police_arrests` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `officer_citizenid` VARCHAR(32) NOT NULL, `subject_citizenid` VARCHAR(32) NOT NULL,
    `reason` VARCHAR(512) NOT NULL DEFAULT '', `case_id` INT UNSIGNED NULL,
    `status` VARCHAR(24) NOT NULL DEFAULT 'festgenommen',
    `released_at` TIMESTAMP NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_arrest_subject` (`subject_citizenid`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_evidence_chain` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `evidence_id` INT UNSIGNED NULL, `case_id` INT UNSIGNED NULL,
    `action` VARCHAR(48) NOT NULL, `actor_citizenid` VARCHAR(32) NOT NULL,
    `note` VARCHAR(512) NOT NULL DEFAULT '',
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_chain_evidence` (`evidence_id`,`created_at`),
    KEY `idx_chain_case` (`case_id`,`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_police_cameras` (
    `camera_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL,
    `city_name` VARCHAR(64) NOT NULL DEFAULT 'Eisenach',
    `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL DEFAULT 30,
    `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`camera_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_police_pursuits` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `officer_citizenid` VARCHAR(32) NOT NULL, `subject_citizenid` VARCHAR(32) NOT NULL,
    `reason` VARCHAR(255) NOT NULL DEFAULT '', `status` VARCHAR(24) NOT NULL DEFAULT 'aktiv',
    `ended_at` TIMESTAMP NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_pursuit_officer` (`officer_citizenid`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_police_checkpoints` (
    `checkpoint_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL,
    `city_name` VARCHAR(64) NOT NULL DEFAULT 'Eisenach',
    `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL DEFAULT 30,
    `sort_order` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (`checkpoint_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_police_patrols` (
    `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
    `officer_citizenid` VARCHAR(32) NOT NULL, `status` VARCHAR(24) NOT NULL DEFAULT 'aktiv',
    `checkpoints_done` INT UNSIGNED NOT NULL DEFAULT 0, `bonus` DECIMAL(10,2) NOT NULL DEFAULT 0,
    `ended_at` TIMESTAMP NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`), KEY `idx_patrol_officer` (`officer_citizenid`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_police_patrol_points` (
    `patrol_id` INT UNSIGNED NOT NULL, `checkpoint_key` VARCHAR(64) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`patrol_id`,`checkpoint_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_police_cameras (camera_key,label,city_name,x,y,z) VALUES
('cam_rathaus_eisenach','Kamera Rathaus Eisenach','Eisenach',441.0,-981.0,30.7),
('cam_bahnhof_eisenach','Kamera Bahnhof Eisenach','Eisenach',-1042.0,-2745.0,21.0),
('cam_opel_eisenach','Kamera Opel-Werk Eisenach','Eisenach',1200.0,-1800.0,30.0),
('cam_wartburg','Kamera Wartburg','Eisenach',-1200.0,1200.0,80.0),
('cam_hauptmarkt_gotha','Kamera Hauptmarkt Gotha','Gotha',-600.0,600.0,35.0),
('cam_bahnhof_gotha','Kamera Bahnhof Gotha','Gotha',-900.0,300.0,30.0),
('cam_schloss_gotha','Kamera Schloss Friedenstein','Gotha',-700.0,800.0,45.0),
('cam_klinikum_eisenach','Kamera St. Georg Klinikum','Eisenach',300.0,-1400.0,30.0)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_name=VALUES(city_name),x=VALUES(x),y=VALUES(y),z=VALUES(z),active=1;
INSERT INTO rp_police_checkpoints (checkpoint_key,label,city_name,x,y,z,sort_order) VALUES
('cp_rathaus','Streife Rathaus','Eisenach',441.0,-981.0,30.7,1),
('cp_bahnhof','Streife Bahnhof','Eisenach',-1042.0,-2745.0,21.0,2),
('cp_opel','Streife Opel-Werk','Eisenach',1200.0,-1800.0,30.0,3),
('cp_klinikum','Streife Klinikum','Eisenach',300.0,-1400.0,30.0,4),
('cp_gotha_markt','Streife Hauptmarkt Gotha','Gotha',-600.0,600.0,35.0,5),
('cp_gotha_bahnhof','Streife Bahnhof Gotha','Gotha',-900.0,300.0,30.0,6)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_name=VALUES(city_name),x=VALUES(x),y=VALUES(y),z=VALUES(z),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('police_control_distance','8','number','Polizei Kontrolle Maximaldistanz Meter'),
('police_arrest_distance','5','number','Polizei Festnahme/Durchsuchung Maximaldistanz Meter'),
('police_camera_radius','350','number','Polizei Kamera-Auswertung Radius Meter'),
('police_checkpoint_radius','60','number','Polizei Streifen-Checkpoint Radius Meter'),
('police_patrol_bonus_per_checkpoint','40','number','Polizei Streifen-Bonus Spielgeld je Checkpoint')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('handschellen','Handschellen','Dienstausruestung Polizei, Festnahme mit /festnahme.','polizei',300,120,40,'handschellen.svg',0,1),
('bodycam','Bodycam','Dienstkamera Polizei, Aufzeichnung zur Akte.','polizei',200,350,100,'bodycam.svg',0,1),
('asservatenbeutel','Asservatenbeutel','Beweisstuecke versiegeln mit /asservat.','polizei',50,25,5,'asservatenbeutel.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('fraktion_polizei','fraktion','Polizei','Leitstelle 110, MDT, Streife','P','polizei',1),
('fraktion_leitstelle110','fraktion','Leitstelle 110','Einsaetze nach Prioritaet','L','leitstelle110',2),
('fraktion_streife','fraktion','Streife','Checkpoints und Bonus','S','streife start',3),
('fraktion_kamera','fraktion','Kameras','Stadt-Kameras auswerten','K','kamera liste',4),
('fraktion_panik','fraktion','Panikknopf','Sofort Unterstuetzung','!','panik',5)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order);
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('fraktionen','polizei_plus','resources/[fraktionen]/polizei_plus',39)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('19_polizei_plus')
ON DUPLICATE KEY UPDATE version=VALUES(version);


-- v15 Grosse Runde: alle offenen Funktionen ohne Live-Test
-- Admin, Feuerwehr/Rettung, Jobs/Crafting, Handy, Wirtschaft/Bank,
-- Haeuser, Fahrzeuge, Crime/Heists, Stadtleben, Freizeit. Alles SQL,
-- 100% Selfmade, Menues dunkel/orange, kein echtes Geld/Krypto.
CREATE TABLE IF NOT EXISTS `rp_maintenance` (`id` INT NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 0, `message` VARCHAR(255) NOT NULL DEFAULT '', `updated_by` VARCHAR(64) NULL, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_maintenance (id,active,message) VALUES (1,0,'') ON DUPLICATE KEY UPDATE id=VALUES(id);
CREATE TABLE IF NOT EXISTS `rp_team_notes` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `admin_citizenid` VARCHAR(32) NOT NULL, `note` VARCHAR(512) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_admin_actions_plus` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `admin_citizenid` VARCHAR(32) NOT NULL, `action` VARCHAR(64) NOT NULL, `target_citizenid` VARCHAR(32) NULL, `note` VARCHAR(255) NOT NULL DEFAULT '', `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_admin_plus_target` (`target_citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_economy_audit` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `admin_citizenid` VARCHAR(32) NOT NULL, `total_balance` DECIMAL(16,2) NOT NULL DEFAULT 0, `player_count` INT NOT NULL DEFAULT 0, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_fire_incidents` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `label` VARCHAR(160) NOT NULL, `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL DEFAULT 30, `status` VARCHAR(24) NOT NULL DEFAULT 'aktiv', `reported_by` VARCHAR(32) NULL, `closed_by` VARCHAR(32) NULL, `closed_at` TIMESTAMP NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_fire_status` (`status`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_water_points` (`point_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `city_name` VARCHAR(64) NOT NULL, `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL DEFAULT 30, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`point_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_medical_records` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `patient_citizenid` VARCHAR(32) NOT NULL, `medic_citizenid` VARCHAR(32) NULL, `diagnosis` VARCHAR(255) NOT NULL, `treatment` VARCHAR(255) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_medical_patient` (`patient_citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_triage` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `patient_citizenid` VARCHAR(32) NOT NULL, `medic_citizenid` VARCHAR(32) NULL, `priority` TINYINT NOT NULL DEFAULT 2, `status` VARCHAR(24) NOT NULL DEFAULT 'offen', `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_triage_status` (`status`,`priority`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_career_progress` (`citizenid` VARCHAR(32) NOT NULL, `job` VARCHAR(64) NOT NULL, `xp` INT NOT NULL DEFAULT 0, `level` INT NOT NULL DEFAULT 1, PRIMARY KEY (`citizenid`,`job`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_contract_board` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `job` VARCHAR(64) NOT NULL DEFAULT 'alle', `title` VARCHAR(160) NOT NULL, `reward` DECIMAL(12,2) NOT NULL DEFAULT 100, `xp` INT NOT NULL DEFAULT 50, `status` VARCHAR(24) NOT NULL DEFAULT 'offen', `taken_by` VARCHAR(32) NULL, `done_at` TIMESTAMP NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_contract_job` (`job`,`status`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_crafting_tree` (`tree_key` VARCHAR(64) NOT NULL, `tier` INT NOT NULL DEFAULT 1, `label` VARCHAR(128) NOT NULL, `xp_required` INT NOT NULL DEFAULT 0, `result_item` VARCHAR(64) NOT NULL, `sort_order` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`tree_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_company_contracts` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `company_id` INT UNSIGNED NOT NULL, `partner_name` VARCHAR(128) NOT NULL, `monthly_amount` DECIMAL(12,2) NOT NULL DEFAULT 0, `note` VARCHAR(255) NOT NULL DEFAULT '', `active` TINYINT(1) NOT NULL DEFAULT 1, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_company_contracts` (`company_id`,`active`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_duty_roster` (`citizenid` VARCHAR(32) NOT NULL, `job` VARCHAR(64) NOT NULL, `shift_label` VARCHAR(32) NOT NULL DEFAULT 'Tagschicht', PRIMARY KEY (`citizenid`,`job`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_promotions` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `job` VARCHAR(64) NOT NULL, `old_grade` INT NOT NULL DEFAULT 0, `new_grade` INT NOT NULL DEFAULT 0, `by_citizenid` VARCHAR(32) NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_phone_groups` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `name` VARCHAR(128) NOT NULL, `owner_citizenid` VARCHAR(32) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_phone_group_members` (`group_id` INT UNSIGNED NOT NULL, `citizenid` VARCHAR(32) NOT NULL, PRIMARY KEY (`group_id`,`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_phone_group_messages` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `group_id` INT UNSIGNED NOT NULL, `citizenid` VARCHAR(32) NOT NULL, `body` VARCHAR(500) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_group_msg` (`group_id`,`created_at`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_phone_calendar` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `title` VARCHAR(160) NOT NULL, `starts_at` TIMESTAMP NOT NULL, PRIMARY KEY (`id`), KEY `idx_calendar` (`citizenid`,`starts_at`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_phone_reminders` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `body` VARCHAR(255) NOT NULL, `remind_at` TIMESTAMP NOT NULL, PRIMARY KEY (`id`), KEY `idx_reminders` (`citizenid`,`remind_at`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_phone_speaker` (`citizenid` VARCHAR(32) NOT NULL, `speaker_on` TINYINT(1) NOT NULL DEFAULT 0, PRIMARY KEY (`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_sos_log` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_standing_orders` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `iban` VARCHAR(64) NOT NULL, `amount` DECIMAL(12,2) NOT NULL, `note` VARCHAR(255) NOT NULL DEFAULT '', `active` TINYINT(1) NOT NULL DEFAULT 1, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_standing` (`citizenid`,`active`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_savings` (`citizenid` VARCHAR(32) NOT NULL, `balance` DECIMAL(14,2) NOT NULL DEFAULT 0, PRIMARY KEY (`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_insurances` (`citizenid` VARCHAR(32) NOT NULL, `kind` VARCHAR(32) NOT NULL, `premium` DECIMAL(12,2) NOT NULL DEFAULT 0, `active_until` TIMESTAMP NULL, PRIMARY KEY (`citizenid`,`kind`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_tax_log` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `income` DECIMAL(14,2) NOT NULL, `tax` DECIMAL(14,2) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_auctions_plus` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `title` VARCHAR(160) NOT NULL, `current_bid` DECIMAL(14,2) NOT NULL DEFAULT 0, `highest_bidder` VARCHAR(32) NULL, `status` VARCHAR(24) NOT NULL DEFAULT 'offen', `ends_at` TIMESTAMP NOT NULL, PRIMARY KEY (`id`), KEY `idx_auction_plus` (`status`,`ends_at`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_auction_bids` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `auction_id` INT UNSIGNED NOT NULL, `citizenid` VARCHAR(32) NOT NULL, `amount` DECIMAL(14,2) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_house_rentals` (`house_id` INT UNSIGNED NOT NULL, `owner_citizenid` VARCHAR(32) NOT NULL, `tenant_citizenid` VARCHAR(32) NULL, `rent` DECIMAL(12,2) NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`house_id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_house_roommates` (`house_id` INT UNSIGNED NOT NULL, `citizenid` VARCHAR(32) NOT NULL, PRIMARY KEY (`house_id`,`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_house_upgrades` (`house_id` INT UNSIGNED NOT NULL, `upgrade_key` VARCHAR(32) NOT NULL, `cost` DECIMAL(12,2) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`house_id`,`upgrade_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_foreclosures` (`house_id` INT UNSIGNED NOT NULL, `min_bid` DECIMAL(14,2) NOT NULL, `status` VARCHAR(24) NOT NULL DEFAULT 'offen', PRIMARY KEY (`house_id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_rental_catalog` (`model` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `price_day` DECIMAL(12,2) NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`model`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_vehicle_rentals` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `model` VARCHAR(64) NOT NULL, `plate` VARCHAR(16) NOT NULL, `price_day` DECIMAL(12,2) NOT NULL, `until_at` TIMESTAMP NULL, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_vehicle_leasing` (`citizenid` VARCHAR(32) NOT NULL, `plate` VARCHAR(16) NOT NULL, `monthly_rate` DECIMAL(12,2) NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`citizenid`,`plate`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_vehicle_insurance` (`citizenid` VARCHAR(32) NOT NULL, `plate` VARCHAR(16) NOT NULL, `premium` DECIMAL(12,2) NOT NULL, `active_until` TIMESTAMP NULL, PRIMARY KEY (`citizenid`,`plate`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_vehicle_mileage` (`plate` VARCHAR(16) NOT NULL, `km` DECIMAL(12,1) NOT NULL DEFAULT 0, PRIMARY KEY (`plate`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_impound_auctions` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `model` VARCHAR(64) NOT NULL, `plate` VARCHAR(16) NOT NULL, `min_bid` DECIMAL(14,2) NOT NULL, `status` VARCHAR(24) NOT NULL DEFAULT 'offen', `ends_at` TIMESTAMP NOT NULL, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_heist_blueprints` (`blueprint_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `team_size` INT NOT NULL DEFAULT 2, `min_police` INT NOT NULL DEFAULT 2, `loot` DECIMAL(14,2) NOT NULL DEFAULT 5000, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`blueprint_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_heist_plans` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `leader_citizenid` VARCHAR(32) NOT NULL, `blueprint_key` VARCHAR(64) NOT NULL, `status` VARCHAR(24) NOT NULL DEFAULT 'planung', `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_territory_wars` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `attacker_gang` BIGINT UNSIGNED NOT NULL, `territory` VARCHAR(96) NOT NULL, `status` VARCHAR(24) NOT NULL DEFAULT 'aktiv', `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_fence_sales` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `item_key` VARCHAR(64) NOT NULL, `amount` INT NOT NULL, `price` DECIMAL(12,2) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_escape_plans` (`citizenid` VARCHAR(32) NOT NULL, `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `z` FLOAT NOT NULL, `label` VARCHAR(128) NOT NULL DEFAULT '', PRIMARY KEY (`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_events` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `title` VARCHAR(160) NOT NULL, `city_name` VARCHAR(64) NOT NULL DEFAULT 'Eisenach', `x` FLOAT NOT NULL DEFAULT 0, `y` FLOAT NOT NULL DEFAULT 0, `starts_at` TIMESTAMP NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_event_signups` (`event_id` INT UNSIGNED NOT NULL, `citizenid` VARCHAR(32) NOT NULL, PRIMARY KEY (`event_id`,`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_hotels` (`hotel_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `city_name` VARCHAR(64) NOT NULL, `price_night` DECIMAL(12,2) NOT NULL, `x` FLOAT NOT NULL, `y` FLOAT NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`hotel_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_hotel_bookings` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `hotel_key` VARCHAR(64) NOT NULL, `price` DECIMAL(12,2) NOT NULL, `until_at` TIMESTAMP NULL, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_court_calendar` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `case_id` INT UNSIGNED NOT NULL, `hearing_at` TIMESTAMP NOT NULL, `room` VARCHAR(96) NOT NULL, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_lawyers` (`lawyer_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `fee` DECIMAL(12,2) NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`lawyer_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_lawyer_hires` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `lawyer_key` VARCHAR(64) NOT NULL, `fee` DECIMAL(12,2) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_license_classes` (`class_key` VARCHAR(32) NOT NULL, `label` VARCHAR(128) NOT NULL, `price` DECIMAL(12,2) NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`class_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_seasons` (`season_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `starts_at` DATE NOT NULL, `ends_at` DATE NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`season_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_clubs` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `name` VARCHAR(128) NOT NULL, `owner_citizenid` VARCHAR(32) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_club_members` (`club_id` INT UNSIGNED NOT NULL, `citizenid` VARCHAR(32) NOT NULL, `role` VARCHAR(32) NOT NULL DEFAULT 'mitglied', PRIMARY KEY (`club_id`,`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_tournaments` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `title` VARCHAR(160) NOT NULL, `prize` DECIMAL(12,2) NOT NULL DEFAULT 500, `starts_at` TIMESTAMP NOT NULL, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`id`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_tournament_signups` (`tournament_id` INT UNSIGNED NOT NULL, `citizenid` VARCHAR(32) NOT NULL, PRIMARY KEY (`tournament_id`,`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_collections` (`citizenid` VARCHAR(32) NOT NULL, `collection_key` VARCHAR(64) NOT NULL, `amount` INT NOT NULL DEFAULT 0, PRIMARY KEY (`citizenid`,`collection_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_hobbies` (`citizenid` VARCHAR(32) NOT NULL, `hobby_key` VARCHAR(64) NOT NULL, `xp` INT NOT NULL DEFAULT 0, PRIMARY KEY (`citizenid`,`hobby_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_garden_plots` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `crop` VARCHAR(64) NOT NULL, `ready_at` TIMESTAMP NOT NULL, `harvested` TINYINT(1) NOT NULL DEFAULT 0, PRIMARY KEY (`id`), KEY `idx_garden` (`citizenid`,`harvested`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO rp_water_points (point_key,label,city_name,x,y,z) VALUES
('wasser_rathaus','Hydrant Rathaus','Eisenach',441,-981,30),('wasser_bahnhof','Hydrant Bahnhof','Eisenach',-1042,-2745,21),
('wasser_opel','Hydrant Opel-Werk','Eisenach',1200,-1800,30),('wasser_gotha','Hydrant Hauptmarkt','Gotha',-600,600,35)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_name=VALUES(city_name),x=VALUES(x),y=VALUES(y),active=1;
INSERT INTO rp_contract_board (job,title,reward,xp) VALUES
('alle','Stadtlieferung Eisenach',250,60),('mechanic','Fahrzeug-Service Auftrag',400,80),('taxi','VIP-Fahrt Gotha',350,70),
('police','Streifen-Auftrag Altstadt',300,60),('ambulance','Patiententransport Gotha',350,70),('feuerwehr','Brandschutz-Pruefung',300,60),
('opel','Sonderschicht Opel-Werk',500,100),('alle','Marktstand Hilfe',200,40)
ON DUPLICATE KEY UPDATE title=VALUES(title);
INSERT INTO rp_crafting_tree (tree_key,tier,label,xp_required,result_item,sort_order) VALUES
('craft_basis',1,'Basis Handwerk',0,'werkzeug',1),('craft_reparatur',2,'Reparatur-Kit',250,'reparaturkit',2),
('craft_elektronik',3,'Elektronik',750,'funkgeraet',3),('craft_meister',4,'Meister-Werkstatt',1500,'reparaturset',4)
ON DUPLICATE KEY UPDATE label=VALUES(label),xp_required=VALUES(xp_required),result_item=VALUES(result_item),active=1;
INSERT INTO rp_rental_catalog (model,label,price_day) VALUES
('asea','Kleinwagen',120),('sultan','Limousine',220),('baller','SUV',320),('bati','Motorrad',180),('burrito','Transporter',260)
ON DUPLICATE KEY UPDATE label=VALUES(label),price_day=VALUES(price_day),active=1;
INSERT INTO rp_heist_blueprints (blueprint_key,label,team_size,min_police,loot) VALUES
('bank_eisenach','Bank Eisenach',3,3,25000),('juwelier_gotha','Juwelier Gotha',2,2,15000),
('geldtransporter','Geldtransporter',3,2,20000),('tresor_opel','Tresor Opel-Werk',4,4,35000)
ON DUPLICATE KEY UPDATE label=VALUES(label),team_size=VALUES(team_size),min_police=VALUES(min_police),loot=VALUES(loot),active=1;
INSERT INTO rp_events (title,city_name,x,y,starts_at) VALUES
('Stadtfest Eisenach','Eisenach',441,-981,DATE_ADD(NOW(),INTERVAL 7 DAY)),
('Wochenmarkt Gotha','Gotha',-600,600,DATE_ADD(NOW(),INTERVAL 3 DAY)),
('Wartburg-Fest','Eisenach',-1200,1200,DATE_ADD(NOW(),INTERVAL 14 DAY)),
('Weihnachtsmarkt Eisenach','Eisenach',441,-981,DATE_ADD(NOW(),INTERVAL 1 DAY))
ON DUPLICATE KEY UPDATE title=VALUES(title);
INSERT INTO rp_hotels (hotel_key,label,city_name,price_night,x,y) VALUES
('hotel_wartburg','Hotel Wartburgblick','Eisenach',120,-1100,1100),('hotel_altstadt','Hotel Altstadt Eisenach','Eisenach',85,441,-981),
('hotel_friedenstein','Hotel Friedenstein Gotha','Gotha',95,-700,800)
ON DUPLICATE KEY UPDATE label=VALUES(label),price_night=VALUES(price_night),active=1;
INSERT INTO rp_lawyers (lawyer_key,label,fee) VALUES
('anwalt_basis','Kanzlei Eisenach Basis',500),('anwalt_straf','Strafverteidigung Thueringen',1500),('anwalt_premium','Premium Kanzlei Gotha',3000)
ON DUPLICATE KEY UPDATE label=VALUES(label),fee=VALUES(fee),active=1;
INSERT INTO rp_license_classes (class_key,label,price) VALUES
('fuehrerschein_b','Fuehrerschein Klasse B Auto',1200),('fuehrerschein_a','Motorrad Klasse A',900),
('fuehrerschein_c','LKW Klasse C',2500),('fuehrerschein_d','Bus Klasse D',2200),('bootschein','Bootschein',700)
ON DUPLICATE KEY UPDATE label=VALUES(label),price=VALUES(price),active=1;
INSERT INTO rp_seasons (season_key,label,starts_at,ends_at) VALUES
('weihnachten','Weihnachtsmarkt Saison','2026-12-01','2026-12-26'),('stadtfest','Stadtfest Saison','2027-06-01','2027-06-30'),
('ostern','Ostermarkt Saison','2027-03-20','2027-04-05'),('silvester','Silvester Eisenach','2026-12-31','2027-01-01')
ON DUPLICATE KEY UPDATE label=VALUES(label),starts_at=VALUES(starts_at),ends_at=VALUES(ends_at),active=1;
INSERT INTO rp_tournaments (title,prize,starts_at) VALUES
('ThSV Fan-Turnier Eisenach',1000,DATE_ADD(NOW(),INTERVAL 5 DAY)),('Rennturnier Eisenach-Gotha',2000,DATE_ADD(NOW(),INTERVAL 9 DAY)),
('Angelturnier Hoersel',750,DATE_ADD(NOW(),INTERVAL 4 DAY))
ON DUPLICATE KEY UPDATE title=VALUES(title);
INSERT INTO rp_auctions_plus (title,current_bid,ends_at) VALUES
('Wartburg-Andenken Sammlung',250,DATE_ADD(NOW(),INTERVAL 2 DAY)),('Opel Klassiker Gutschein',5000,DATE_ADD(NOW(),INTERVAL 3 DAY))
ON DUPLICATE KEY UPDATE title=VALUES(title);
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('fire_incident_bonus','150','number','Feuerwehr Brand-Bonus Spielgeld'),('medical_transport_bonus','120','number','Rettung Transport-Bonus Spielgeld'),
('savings_interest_pct','2','number','Sparkonto Zinsen Prozent'),('income_tax_pct','10','number','Einkommensteuer Prozent Spielgeld'),
('loan_interest_pct','6','number','Kreditrechner Zinsen Prozent'),('leasing_rate_default','350','number','Leasing Rate Spielgeld'),
('vehicle_insurance_premium','90','number','Fahrzeugversicherung Spielgeld'),('fence_factor','0.6','number','Hehler Auszahlungsfaktor'),
('gang_tax_pct','5','number','Gangsteuer Prozent Spielgeld'),('club_found_cost','1000','number','Verein gruenden Spielgeld'),
('garden_harvest_reward','180','number','Garten Ernte Spielgeld')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('feuerloescher','Feuerloescher','Feuerwehr Ausruestung, Brandherd melden/loeschen.','feuerwehr',4000,180,60,'feuerloescher.svg',0,1),
('rettungsrucksack','Rettungsrucksack','Rettungsdienst Ausruestung fuer Triage/Transport.','rettung',3000,250,80,'rettungsrucksack.svg',0,1),
('bauplan_heist','Heist-Bauplan','Planung fuer Heists, nur Spielgeld.','crime',50,1000,300,'bauplan_heist.svg',1,1),
('versicherungspolice','Versicherungspolice','Nachweis Versicherung Eisenach RP.','wirtschaft',20,0,0,'versicherungspolice.svg',1,1),
('mietvertrag','Mietvertrag','Haus mieten/vermieten Nachweis.','immobilien',20,0,0,'mietvertrag.svg',1,1),
('leasingvertrag','Leasingvertrag','Fahrzeug-Leasing Nachweis.','fahrzeuge',20,0,0,'leasingvertrag.svg',1,1),
('hotelkarte','Hotelkarte','Hotelzimmer Eisenach/Gotha.','stadt',20,0,0,'hotelkarte.svg',1,1),
('anwaltkarte','Anwaltskarte','Anwalt beauftragen Nachweis.','gericht',20,0,0,'anwaltkarte.svg',1,1),
('vereinsausweis','Vereinsausweis','Verein Eisenach RP Mitglied.','freizeit',20,0,0,'vereinsausweis.svg',1,1),
('turnierpokal','Turnierpokal','Sportturnier Gewinn Eisenach RP.','freizeit',1000,0,250,'turnierpokal.svg',1,1),
('gartengeraet','Gartengeraet','Garten pflanzen und ernten.','freizeit',1500,90,30,'gartengeraet.svg',0,1),
('auftragszettel','Auftragszettel','Auftragsbrett Job-Auftrag.','job',20,0,0,'auftragszettel.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('gruppenchat','Gruppenchat','fa-solid fa-users','/gruppenchat',11),('kalender','Kalender','fa-solid fa-calendar','/kalender',12),
('erinnerung','Erinnerung','fa-solid fa-bell','/erinnerung',13),('sos','SOS Notruf','fa-solid fa-triangle-exclamation','/sos',14),
('veranstaltung','Veranstaltungen','fa-solid fa-ticket','/veranstaltung',15)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('admin_plus','admin','Admin Plus','Spielerakte, Audit, Wartung','A','adminplus',2),
('fraktion_feuerwehr','fraktion','Feuerwehr Plus','Brandherde, Wasserstellen','F','feuerwehrplus',6),
('fraktion_rettung','fraktion','Rettung Plus','Triage, Patientenakte','R','rettungplus',7),
('job_karriere','job','Karriere','Level, Auftraege, Crafting','K','karriere',5),
('job_auftraege','job','Auftragsbrett','Bonus und XP','A','auftragsbrett',6),
('handy_gruppen','handy','Gruppenchat','Gruppen und Nachrichten','G','gruppenchat',4),
('handy_kalender','handy','Kalender','Termine und Erinnerungen','K','kalender',5),
('handy_sos','handy','SOS','Notruf Polizei+Rettung','!','sos',6),
('bank_dauerauftrag','bank','Dauerauftrag','Monatlich automatisch','D','dauerauftrag',3),
('bank_sparkonto','bank','Sparkonto','Sparen mit Zinsen','S','sparkonto',4),
('bank_versicherung','bank','Versicherung','Auto, Haus, Leben','V','versicherung',5),
('haus_mieten','haus','Mieten','Mietobjekte ansehen','M','mieten',3),
('haus_ausbau','haus','Hausausbau','Garten, Garage, Sicherheit','A','hausausbau',4),
('fahrzeug_miete','fahrzeug','Autovermietung','Mietwagen 24 Std.','M','autovermietung',2),
('fahrzeug_leasing','fahrzeug','Leasing','Rate und Versicherung','L','leasing',3),
('haupt_stadtleben','haupt','Stadtleben','Events, Hotel, Gericht','S','stadtleben',6),
('haupt_freizeit','haupt','Freizeit','Verein, Turnier, Garten','F','freizeit',7)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order);
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('core','admin_plus','resources/[core]/admin_plus',40),('fraktionen','einsatz_plus','resources/[fraktionen]/einsatz_plus',41),
('jobs','jobs_plus','resources/[jobs]/jobs_plus',42),('spieler','handy_plus','resources/[spieler]/handy_plus',43),
('wirtschaft','wirtschaft_plus','resources/[wirtschaft]/wirtschaft_plus',44),('immobilien','haeuser_plus','resources/[immobilien]/haeuser_plus',45),
('fahrzeuge','fahrzeuge_plus','resources/[fahrzeuge]/fahrzeuge_plus',46),('crime','crime_plus','resources/[crime]/crime_plus',47),
('core','stadtleben_plus','resources/[core]/stadtleben_plus',48),('spieler','freizeit_plus','resources/[spieler]/freizeit_plus',49)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('20_v15_alle_funktionen')
ON DUPLICATE KEY UPDATE version=VALUES(version);



-- v16 Systemcheck + Live-Test-Vorbereitung (alles SQL, eine Datei)
CREATE TABLE IF NOT EXISTS `rp_system_checks` (`check_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `category` VARCHAR(64) NOT NULL DEFAULT 'datenbank', `min_expected` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`check_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_system_check_runs` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `admin_citizenid` VARCHAR(32) NOT NULL DEFAULT 'console', `ok_count` INT NOT NULL DEFAULT 0, `warn_count` INT NOT NULL DEFAULT 0, `details` TEXT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_check_runs_created` (`created_at`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_livetest_steps` (`step_key` VARCHAR(64) NOT NULL, `category` VARCHAR(64) NOT NULL, `title` VARCHAR(160) NOT NULL, `instruction` VARCHAR(255) NOT NULL DEFAULT '', `command_hint` VARCHAR(128) NOT NULL DEFAULT '', `sort_order` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`step_key`), KEY `idx_livetest_sort` (`sort_order`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_livetest_progress` (`step_key` VARCHAR(64) NOT NULL, `status` VARCHAR(16) NOT NULL DEFAULT 'offen', `note` VARCHAR(255) NULL, `updated_by` VARCHAR(32) NOT NULL DEFAULT 'console', `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, PRIMARY KEY (`step_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_system_checks (check_key,label,category,min_expected) VALUES
('tabellen','SQL-Tabellen (rp_*)','datenbank',200),('items','Items mit Bildern','items',100),
('haeuser','Kaufbare Haeuser','immobilien',100),('jobs','Jobs/Fraktionen','jobs',10),
('orte','Orte/Blips','stadt',50),('settings','Einstellungen','datenbank',100),
('resources','Resources in Registry','system',45),('aktivitaeten','Aktivitaeten','stadtleben',30)
ON DUPLICATE KEY UPDATE label=VALUES(label),category=VALUES(category),min_expected=VALUES(min_expected),active=1;
INSERT INTO rp_livetest_steps (step_key,category,title,instruction,command_hint,sort_order) VALUES
('db_import','installation','Eine SQL importiert','sql/eisenach_rp_komplett.sql ohne Fehler in MariaDB importiert','/dbstatus',1),
('server_start','installation','Server startet ohne Fehler','txAdmin-Konsole ohne rote Fehler der eisenach-Resources','/systemcheck',2),
('login_hud','spieler','Login, Charakter, HUD','Charakter erstellen, HUD klein oben rechts, F5 Charakter','/charakter',3),
('handy_sim','spieler','Handy + SIM','Taste I oeffnet Handy, SIM kaufen, Anruf/SMS, Notruf 110/112','/handyladen',4),
('bank_bezahlen','wirtschaft','Bank + Bezahlen','Konto, EC-Karte PIN, Shop-Kauf mit Methode','/konto',5),
('jobcenter','jobs','Jobcenter-Job','Job direkt annehmen, Dienst, Aufgabe, Gehalt','/jobcenter',6),
('fraktion','fraktionen','Fraktion per Bewerbung','Polizei/Feuerwehr/Rettung nur per /fraktion','/fraktion',7),
('opel_kette','jobs','Opel-Produktionskette','7 Stationen der Reihe nach, Schichtbonus','/opel',8),
('polizei_110','fraktionen','Polizei 110 + MDT','Handy-Anruf an Leitstelle, Einsatz, MDT-Akte','/mdt',9),
('feuerwehr_e57','fraktionen','Feuerwehr E57 + Divera','112 Feuer: E57-Sirene Stadt, Divera Feuerwehr+Rettung, Rettung ohne Sirene','/probealarm',10),
('haus_kauf','immobilien','Haus kaufen + betreten','Alle Haeuser kaufbar, Lager/Kleiderschrank/Moebel','/haeuserliste',11),
('fahrzeug','fahrzeuge','Fahrzeug kaufen + Garage','Autohaus, Garage, Einparken, Werkstatt','/fahrzeugmenu',12),
('gotha_reise','stadt','Gotha-Reise','Bus/Taxi Eisenach-Gotha, Gotha-Orte und Haeuser','/verbindung',13),
('crime_zeugen','crime','Crime + NPC-Zeugen','Bankraub Mindest-Polizei, NPC ruft 110, Fahndung','/aktivitaeten',14),
('admin_ace','admin','Admin-Rechte ACE','Owner/Admin/Mod/Support Grenzen, Report, Ban/Warn','/adminplus',15),
('items_bilder','items','Items mit Bildern','F6 Itemliste mit Suche, Bilder sichtbar','/items',16),
('mining','jobs','Mining nur Spielgeld','Wartburg-Coin Anlage, Strom, Verkauf Tageslimit','/mining',17),
('backup','installation','Backup eingerichtet','MariaDB-Dump + resources/config gesichert, Restore geprueft','/backupinfo',18)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),instruction=VALUES(instruction),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('systemcheck_min_interval_sec','10','number','Systemcheck Mindestabstand Sekunden'),
('livetest_enabled','1','number','Live-Test-Checkliste aktiv 1/0')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('admin_systemcheck','admin','Systemcheck','Datenbank-Diagnose','S','systemcheck',3),
('admin_livetest','admin','Live-Test','Checkliste abhaken','L','livetest',4),
('admin_dbstatus','admin','DB-Status','Tabellen und Migrationen','D','dbstatus',5)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order);
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('core','system_check','resources/[core]/system_check',50)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('21_v16_systemcheck_livetest')
ON DUPLICATE KEY UPDATE version=VALUES(version);


-- v17 Menues ueberall: alle Bereiche, Suche, Favoriten, Verlauf, ox_target/E
CREATE TABLE IF NOT EXISTS `rp_menu_categories` (`category` VARCHAR(32) NOT NULL, `label` VARCHAR(64) NOT NULL, `icon` VARCHAR(8) NOT NULL DEFAULT 'E', `sort_order` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`category`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_menu_favorites` (`citizenid` VARCHAR(32) NOT NULL, `menu_key` VARCHAR(64) NOT NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`citizenid`,`menu_key`), KEY `idx_menu_fav_cid` (`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_menu_history` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `menu_key` VARCHAR(64) NOT NULL, `used_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_menu_hist` (`citizenid`,`used_at`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_menu_targets` (`target_key` VARCHAR(64) NOT NULL, `loc_key` VARCHAR(64) NOT NULL, `category` VARCHAR(32) NOT NULL, `label` VARCHAR(128) NOT NULL, `radius` DECIMAL(5,2) NOT NULL DEFAULT 3.00, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`target_key`), KEY `idx_menu_target_loc` (`loc_key`,`active`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_menu_categories (category,label,icon,sort_order) VALUES
('haupt','Hauptmenü','E',1),
('favoriten','Favoriten','★',2),
('verlauf','Verlauf','↺',3),
('polizei','Polizei','P',4),
('feuerwehr','Feuerwehr','F',5),
('rettung','Rettung','R',6),
('gericht','Gericht','G',7),
('fraktion','Fraktion','F',8),
('job','Jobs','J',9),
('handy','Handy','H',10),
('bank','Bank','B',11),
('haus','Häuser','H',12),
('fahrzeug','Fahrzeuge','F',13),
('admin','Admin','A',14),
('crime','Crime','C',15),
('stadt','Stadt','S',16),
('freizeit','Freizeit','F',17),
('inventar','Inventar','I',18),
('charakter','Charakter','C',19),
('emotes','Emotes','E',20)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v17_haupt_1','haupt','Charakter','Profil, Ausweis, Schufa','C','charakter',1),
('v17_haupt_2','haupt','Inventar','Items mit Bildern','I','inventar',2),
('v17_haupt_3','haupt','Handy','Anrufe, SMS, Apps','H','handyapps',3),
('v17_haupt_4','haupt','Stadt','Eisenach, Gotha, Orte','S','stadt',4),
('v17_haupt_5','haupt','Hilfe','Alle Befehle','H','hilfe',5),
('v17_haupt_6','haupt','Regeln','Serverregeln','R','regeln',6),
('v17_haupt_7','haupt','Spielerliste','Wer ist online','S','spielerliste',7),
('v17_haupt_8','haupt','Tagesaufgaben','Aufgaben und Erfolge','T','tagesaufgaben',8),
('v17_haupt_9','haupt','KI-Assistent','Support und Stadtinfo','K','ki',9),
('v17_haupt_10','haupt','Einreise','Whitelist-Bewerbung','E','einreise',10),
('v17_haupt_11','haupt','Wetter','Wetter Eisenach','W','wetter',11),
('v17_haupt_12','haupt','Serverstatus','Status ansehen','S','serverstatus',12),
('v17_polizei_1','polizei','Polizei Übersicht','Dienst, Einsätze, MDT','P','polizei',1),
('v17_polizei_2','polizei','Leitstelle 110','Prioritäten, Einheiten','L','leitstelle110',2),
('v17_polizei_3','polizei','Einsatz','Aktive Einsätze','E','einsatz',3),
('v17_polizei_4','polizei','MDT','Akten, Berichte, Suche','M','mdt',4),
('v17_polizei_5','polizei','Akte','MDT-Akte öffnen','A','akte',5),
('v17_polizei_6','polizei','Kontrolle','Haftbefehl, Bußgeld, Lizenz','K','kontrolle',6),
('v17_polizei_7','polizei','Festnahme','Handschellen, Gericht','F','festnahme',7),
('v17_polizei_8','polizei','Durchsuchen','Nach Festnahme','D','durchsuchen',8),
('v17_polizei_9','polizei','Entfesseln','Handschellen lösen','E','entfesseln',9),
('v17_polizei_10','polizei','Beweise','Beweise sichern','B','beweis',10),
('v17_polizei_11','polizei','Asservat','Beweiskette, Verlauf','A','asservat',11),
('v17_polizei_12','polizei','Fahndung','Fahndungen ansehen','F','fahndung',12),
('v17_polizei_13','polizei','Haftbefehl','Haftbefehle','H','haftbefehl',13),
('v17_polizei_14','polizei','Kameras','Stadt-Kameras','K','kamera',14),
('v17_polizei_15','polizei','Verfolgung','Funk und Blips','V','verfolgung',15),
('v17_polizei_16','polizei','Streife','Checkpoints und Bonus','S','streife',16),
('v17_polizei_17','polizei','Panikknopf','Notfall an alle Einheiten','P','panik',17),
('v17_polizei_18','polizei','Funk','Funkkanal wählen','F','funk',18),
('v17_polizei_19','polizei','Funkkanäle','Alle Kanäle','F','funkkanaele',19),
('v17_polizei_20','polizei','Zeugen','NPC-Zeugen-Meldungen','Z','zeugen',20),
('v17_polizei_21','polizei','Spuren','Spuren auswerten','S','spuren',21),
('v17_polizei_22','polizei','Bußgeld','Bußgeld ausstellen','B','busgeld',22),
('v17_polizei_23','polizei','Rechnungen','Rechnungen stellen','R','rechnungen',23),
('v17_polizei_24','polizei','Notruf 110','Polizei anrufen','N','110',24),
('v17_feuerwehr_1','feuerwehr','Feuerwehr Plus','Brandherde, Wasserstellen','F','feuerwehrplus',1),
('v17_feuerwehr_2','feuerwehr','Brandherd','Brand melden/löschen','B','brandherd',2),
('v17_feuerwehr_3','feuerwehr','Wasserstelle','Hydranten und Wasser','W','wasserstelle',3),
('v17_feuerwehr_4','feuerwehr','Einsatzplan','Einsätze planen','E','einsatzplan',4),
('v17_feuerwehr_5','feuerwehr','Divera Melder','Bereitschaft, Rückmeldung','D','melder',5),
('v17_feuerwehr_6','feuerwehr','Probealarm','E57 nur Feuerwehr-Leitung','P','probealarm',6),
('v17_feuerwehr_7','feuerwehr','Dienst','Dienst starten/beenden','D','dienst',7),
('v17_feuerwehr_8','feuerwehr','Arbeitskette','Nächste Station','A','kette',8),
('v17_feuerwehr_9','feuerwehr','Funk','Funkkanal wählen','F','funk',9),
('v17_feuerwehr_10','feuerwehr','Leitstelle','112 Einsätze','L','leitstelle',10),
('v17_feuerwehr_11','feuerwehr','Notruf 112','Feuerwehr/Rettung','N','112',11),
('v17_rettung_1','rettung','Rettung Plus','Triage, Patientenakte','R','rettungplus',1),
('v17_rettung_2','rettung','Triage','Patienten einteilen','T','triage',2),
('v17_rettung_3','rettung','Patientenakte','Akte ansehen','P','patientenakte',3),
('v17_rettung_4','rettung','Krankenhaus','Transport und Aufnahme','K','krankenhaus',4),
('v17_rettung_5','rettung','Heilen','Patient behandeln','H','heilen',5),
('v17_rettung_6','rettung','Divera Melder','Bereitschaft, Rückmeldung','D','melder',6),
('v17_rettung_7','rettung','Einsatzplan','Einsätze planen','E','einsatzplan',7),
('v17_rettung_8','rettung','Dienst','Dienst starten/beenden','D','dienst',8),
('v17_rettung_9','rettung','Arbeitskette','Nächste Station','A','kette',9),
('v17_rettung_10','rettung','Funk','Funkkanal wählen','F','funk',10),
('v17_rettung_11','rettung','Leitstelle','112 Einsätze','L','leitstelle',11),
('v17_rettung_12','rettung','Notruf 112','Rettung anrufen','N','112',12),
('v17_gericht_1','gericht','Gerichtstermin','Termine ansehen','G','gerichtstermin',1),
('v17_gericht_2','gericht','Anwalt','Anwalt beauftragen','A','anwalt',2),
('v17_gericht_3','gericht','Anklage','Anklage erheben','A','anklage',3),
('v17_gericht_4','gericht','Verhandeln','Verhandlung führen','V','verhandeln',4),
('v17_gericht_5','gericht','Urteil','Urteil sprechen','U','urteil',5),
('v17_gericht_6','gericht','Haft','Haftstrafen','H','haft',6),
('v17_gericht_7','gericht','Kaution','Kaution zahlen','K','kaution',7),
('v17_gericht_8','gericht','Akte','Gerichtsakte','A','akte',8),
('v17_gericht_9','gericht','Beweise','Beweise vorlegen','B','beweis',9),
('v17_gericht_10','gericht','Bußgeld zahlen','Offene Bußgelder','B','bussgeldzahlen',10),
('v17_gericht_11','gericht','Schulden','Schulden und Schufa','S','schulden',11),
('v17_fraktion_1','fraktion','Fraktion','Bewerbung und Leitung','F','fraktion',1),
('v17_fraktion_2','fraktion','Fraktionen','Alle Fraktionen','F','fraktionen',2),
('v17_fraktion_3','fraktion','Boss-Menü','Leitung, Ränge, Kasse','B','bossmenu',3),
('v17_fraktion_4','fraktion','Leitstelle','110 / 112 Einsätze','L','leitstelle',4),
('v17_fraktion_5','fraktion','Divera Melder','Bereitschaft','D','melder',5),
('v17_fraktion_6','fraktion','Dienst','Dienst starten/beenden','D','dienst',6),
('v17_fraktion_7','fraktion','Funk','Funkkanal wählen','F','funk',7),
('v17_fraktion_8','fraktion','Einsatz','Aktive Einsätze','E','einsatz',8),
('v17_job_1','job','Jobcenter','Jobs direkt annehmen','J','jobcenter',1),
('v17_job_2','job','Arbeitsagentur','Jobs und Hilfe','A','arbeitsagentur',2),
('v17_job_3','job','Dienst','Dienst starten/beenden','D','dienst',3),
('v17_job_4','job','Arbeit','Aufgabe ausführen','A','arbeit',4),
('v17_job_5','job','Arbeitskette','Nächste Station','A','kette',5),
('v17_job_6','job','Karriere','Level und Aufstieg','K','karriere',6),
('v17_job_7','job','Auftragsbrett','Bonus und XP','A','auftragsbrett',7),
('v17_job_8','job','Crafting-Baum','Rezepte und Tech-Tree','C','craftingbaum',8),
('v17_job_9','job','Crafting','Gegenstände herstellen','C','crafting',9),
('v17_job_10','job','Firmenvertrag','Verträge mit Firmen','F','firmenvertrag',10),
('v17_job_11','job','Dienstplan','Schichten planen','D','dienstplan',11),
('v17_job_12','job','Beförderung','Aufstieg beantragen','B','befoerderung',12),
('v17_job_13','job','Zweitjob','Zweitjob verwalten','Z','zweitjob',13),
('v17_job_14','job','Skills','Fähigkeiten','S','skills',14),
('v17_job_15','job','Job-Hilfe','Hilfe zum Job','J','jobhilfe',15),
('v17_job_16','job','Opel-Werk','Produktionskette','O','opel',16),
('v17_job_17','job','Opel-Status','Schicht und Qualität','O','opelstatus',17),
('v17_job_18','job','Schichtziel','Ziel und Bonus','S','schichtziel',18),
('v17_job_19','job','Mining','Wartburg-Coin, nur Spielgeld','M','mining',19),
('v17_job_20','job','Werkstatt','Reparatur und Tuning','W','werkstatt',20),
('v17_job_21','job','Taxi','Fahrgäste und Sterne','T','taxiinfo',21),
('v17_job_22','job','Bus','Linien und Fahrplan','B','businfo',22),
('v17_job_23','job','Paketdienst','Touren','P','paketinfo',23),
('v17_job_24','job','Lieferung','Lieferungen','L','lieferunginfo',24),
('v17_job_25','job','Müllabfuhr','Routen','M','muellinfo',25),
('v17_job_26','job','Shop','Kasse und Regale','S','shopinfo',26),
('v17_job_27','job','Firma','Eigene Firma','F','firma',27),
('v17_job_28','job','Lieferkette','Großhandel, Bestellungen','L','lieferkette',28),
('v17_job_29','job','Pacht','Betrieb pachten','P','pacht',29),
('v17_handy_1','handy','Handy-Apps','Alle Apps','H','handyapps',1),
('v17_handy_2','handy','Handy Plus','Gruppen, Kalender, SOS','H','handyplus',2),
('v17_handy_3','handy','Anrufen','Spieler anrufen','A','anrufen',3),
('v17_handy_4','handy','Anrufe','Aktive und verpasste','A','anrufe',4),
('v17_handy_5','handy','Auflegen','Anruf beenden','A','auflegen',5),
('v17_handy_6','handy','Annehmen','Anruf annehmen','A','annehmen',6),
('v17_handy_7','handy','Ablehnen','Anruf ablehnen','A','ablehnen',7),
('v17_handy_8','handy','SMS','Nachrichten','S','sms',8),
('v17_handy_9','handy','Kontakte','Kontaktliste','K','kontakt',9),
('v17_handy_10','handy','Kontakt teilen','Nummer weitergeben','K','kontaktteilen',10),
('v17_handy_11','handy','Gruppenchat','Gruppen und Nachrichten','G','gruppenchat',11),
('v17_handy_12','handy','Kalender','Termine','K','kalender',12),
('v17_handy_13','handy','Erinnerung','Erinnerungen','E','erinnerung',13),
('v17_handy_14','handy','Notizblock','Eigene Notizen','N','notizblock',14),
('v17_handy_15','handy','Lautsprecher','Umgebung hört mit','L','lautsprecher',15),
('v17_handy_16','handy','SOS','Notruf Polizei+Rettung','S','sos',16),
('v17_handy_17','handy','SIM und Anbieter','Prepaid oder Vertrag','S','sim',17),
('v17_handy_18','handy','Handyladen','Modelle kaufen','H','handyladen',18),
('v17_handy_19','handy','Kleinanzeigen','Anzeigen','K','kleinanzeigen',19),
('v17_handy_20','handy','Stadtnachrichten','News','S','news',20),
('v17_handy_21','handy','Dating','Dating-App','D','dating',21),
('v17_handy_22','handy','Wetter','Wetter Eisenach','W','wetter',22),
('v17_bank_1','bank','Bank-Menü','Konto, EC, PayPal, Klarna','B','bankmenu',1),
('v17_bank_2','bank','Konto','Kontostand','K','konto',2),
('v17_bank_3','bank','Kontoauszug','Bewegungen','K','kontoauszug',3),
('v17_bank_4','bank','Einzahlen','Bargeld einzahlen','E','einzahlen',4),
('v17_bank_5','bank','Abheben','Bargeld abheben','A','abheben',5),
('v17_bank_6','bank','Überweisen','Geld senden','Ü','ueberweisen',6),
('v17_bank_7','bank','EC-Karte','Girocard und PIN','E','eckarte',7),
('v17_bank_8','bank','Kreditkarte','Visa / Mastercard','K','kreditkarte',8),
('v17_bank_9','bank','PayPal','Ingame-Konto','P','paypal',9),
('v17_bank_10','bank','Klarna','Rechnung und Raten','K','klarna',10),
('v17_bank_11','bank','Dauerauftrag','Monatlich automatisch','D','dauerauftrag',11),
('v17_bank_12','bank','Sparkonto','Sparen mit Zinsen','S','sparkonto',12),
('v17_bank_13','bank','Versicherung','Auto, Haus, Leben','V','versicherung',13),
('v17_bank_14','bank','Steuer','Steuer ansehen','S','steuer',14),
('v17_bank_15','bank','Steuer zahlen','Steuer bezahlen','S','steuerzahlen',15),
('v17_bank_16','bank','Kredit','Sparkassen-Kredit','K','kredit',16),
('v17_bank_17','bank','Kreditrechner','Rate berechnen','K','kreditrechner',17),
('v17_bank_18','bank','Schulden','Schulden ansehen','S','schulden',18),
('v17_bank_19','bank','Schufa','Score und Verlauf','S','schufa',19),
('v17_bank_20','bank','Versteigerung','Auktionen','V','versteigerung',20),
('v17_bank_21','bank','Rechnungen','Offene Rechnungen','R','rechnungen',21),
('v17_haus_1','haus','Häuserliste','120 Häuser, alle kaufbar','H','haeuserliste',1),
('v17_haus_2','haus','Hauskauf','An jedem Wohnhaus','H','hauskauf',2),
('v17_haus_3','haus','Haus Plus','Mieten, Ausbau, Mitbewohner','H','hausplus',3),
('v17_haus_4','haus','Mein Haus','Haus verwalten','M','haus',4),
('v17_haus_5','haus','Betreten','Innenraum betreten','B','hausbetreten',5),
('v17_haus_6','haus','Verlassen','Innenraum verlassen','V','hausverlassen',6),
('v17_haus_7','haus','Hauslager','Lager öffnen','H','hauslager',7),
('v17_haus_8','haus','Kleiderschrank','Outfits','K','kleiderschrank',8),
('v17_haus_9','haus','Möbel','Möbel kaufen/stellen','M','moebel',9),
('v17_haus_10','haus','Schlüssel','Schlüssel verwalten','S','hausschluessel',10),
('v17_haus_11','haus','Rate','Hausrate zahlen','R','hausrate',11),
('v17_haus_12','haus','Verkauf','Haus verkaufen','V','hausverkauf',12),
('v17_haus_13','haus','Anfragen','Kaufanfragen','A','hausanfragen',13),
('v17_haus_14','haus','Genehmigen','Anfrage genehmigen','G','hausgenehmigen',14),
('v17_haus_15','haus','Alarmanlage','Alarm verwalten','A','alarmanlage',15),
('v17_haus_16','haus','Vermieten','Haus vermieten','V','vermieten',16),
('v17_haus_17','haus','Mieten','Mietobjekte','M','mieten',17),
('v17_haus_18','haus','Mitbewohner','Mitbewohner und Schlüssel','M','mitbewohner',18),
('v17_haus_19','haus','Hausausbau','Garten, Garage, Pool','H','hausausbau',19),
('v17_haus_20','haus','Gebäudeversicherung','Haus versichern','G','gebaeudeversicherung',20),
('v17_haus_21','haus','Zwangsversteigerung','Versteigerungen','Z','zwangsversteigerung',21),
('v17_fahrzeug_1','fahrzeug','Fahrzeug-Menü','Schlüssel, Garage, Tuning','F','fahrzeugmenu',1),
('v17_fahrzeug_2','fahrzeug','Fahrzeug Plus','Miete, Leasing, Versicherung','F','fahrzeugplus',2),
('v17_fahrzeug_3','fahrzeug','Meine Fahrzeuge','Fahrzeugliste','M','fahrzeuge',3),
('v17_fahrzeug_4','fahrzeug','Autohaus','Fahrzeug kaufen','A','autohaus',4),
('v17_fahrzeug_5','fahrzeug','Einparken','In Garage einparken','E','einparken',5),
('v17_fahrzeug_6','fahrzeug','Schlüssel','Geben / entziehen','S','schluessel',6),
('v17_fahrzeug_7','fahrzeug','Tuning','Optik und Leistung','T','tuning',7),
('v17_fahrzeug_8','fahrzeug','Werkstatt','Reparatur','W','werkstatt',8),
('v17_fahrzeug_9','fahrzeug','Reparieren','Fahrzeug reparieren','R','repair',9),
('v17_fahrzeug_10','fahrzeug','Tanken','Tankstelle','T','tanken',10),
('v17_fahrzeug_11','fahrzeug','Motor','Motor an/aus','M','motor',11),
('v17_fahrzeug_12','fahrzeug','TÜV','Hauptuntersuchung','T','tuev',12),
('v17_fahrzeug_13','fahrzeug','Fahrschule','Führerschein machen','F','fahrschule',13),
('v17_fahrzeug_14','fahrzeug','Führerscheinklassen','A/B/C/D/Boot','F','fuehrerscheinklassen',14),
('v17_fahrzeug_15','fahrzeug','Autovermietung','Mietwagen 24 Std.','A','autovermietung',15),
('v17_fahrzeug_16','fahrzeug','Leasing','Rate und Versicherung','L','leasing',16),
('v17_fahrzeug_17','fahrzeug','Fahrzeugversicherung','Versichern','F','fahrzeugversicherung',17),
('v17_fahrzeug_18','fahrzeug','Kilometerstand','Kilometer ansehen','K','kilometerstand',18),
('v17_fahrzeug_19','fahrzeug','Abschlepphof','Abgeschleppte Fahrzeuge','A','abschlepphof',19),
('v17_fahrzeug_20','fahrzeug','Abschlepp-Auktion','Fahrzeuge ersteigern','A','abschleppauktion',20),
('v17_fahrzeug_21','fahrzeug','Fahrradverleih','Fahrrad mieten','F','fahrradverleih',21),
('v17_admin_1','admin','Admin Plus','Spielerakte, Audit, Wartung','A','adminplus',1),
('v17_admin_2','admin','Admin','Admin-Menü','A','admin',2),
('v17_admin_3','admin','Admin-Hilfe','Alle Admin-Befehle','A','adminhilfe',3),
('v17_admin_4','admin','Spielersuche','Spieler finden','S','spielersuche',4),
('v17_admin_5','admin','Spielerakte','Akte ansehen','S','spielerakte',5),
('v17_admin_6','admin','Spielerinfo','Infos zum Spieler','S','spielerinfo',6),
('v17_admin_7','admin','Reports','Offene Reports','R','reports',7),
('v17_admin_8','admin','Report übernehmen','Report bearbeiten','R','reportuebernehmen',8),
('v17_admin_9','admin','Report schließen','Report schließen','R','closereport',9),
('v17_admin_10','admin','Teamnotiz','Notizen fürs Team','T','teamnotiz',10),
('v17_admin_11','admin','Admin-Notizen','Notizen ansehen','A','adminnotizen',11),
('v17_admin_12','admin','Admin-Rolle','Rollen verwalten','A','adminrolle',12),
('v17_admin_13','admin','Wirtschaftsaudit','Geldflüsse prüfen','W','wirtschaftsaudit',13),
('v17_admin_14','admin','Wartung','Wartungsmodus','W','wartung',14),
('v17_admin_15','admin','Systemcheck','Datenbank-Diagnose','S','systemcheck',15),
('v17_admin_16','admin','DB-Status','Tabellen und Migrationen','D','dbstatus',16),
('v17_admin_17','admin','Live-Test','Checkliste abhaken','L','livetest',17),
('v17_admin_18','admin','Backup-Info','Backup-Ablauf','B','backupinfo',18),
('v17_admin_19','admin','DB neu laden','SQL-Daten neu laden','D','dbreload',19),
('v17_admin_20','admin','Whitelist','Whitelist verwalten','W','whitelist',20),
('v17_admin_21','admin','Einreise','Bewerbungen entscheiden','E','einreise',21),
('v17_admin_22','admin','Ankündigung','Server-Ankündigung','A','announce',22),
('v17_admin_23','admin','Teleport','Zu Spieler/Ort','T','goto',23),
('v17_admin_24','admin','Zurück','Zurück teleportieren','Z','returnback',24),
('v17_admin_25','admin','NoClip','Fliegen','N','noclip',25),
('v17_admin_26','admin','Unsichtbar','Invisible','U','invisible',26),
('v17_admin_27','admin','Godmode','Unverwundbar','G','godmode',27),
('v17_admin_28','admin','Heilen','Spieler heilen','H','heal',28),
('v17_admin_29','admin','Wiederbeleben','Spieler reviven','W','revive',29),
('v17_admin_30','admin','Einfrieren','Spieler freeze','E','freeze',30),
('v17_admin_31','admin','Auftauen','Spieler unfreeze','A','unfreeze',31),
('v17_admin_32','admin','Kick','Spieler kicken','K','kick',32),
('v17_admin_33','admin','Ban','Spieler bannen','B','ban',33),
('v17_admin_34','admin','Unban','Ban aufheben','U','unban',34),
('v17_admin_35','admin','Warn','Verwarnung','W','warn',35),
('v17_admin_36','admin','Warns','Verwarnungen ansehen','W','warns',36),
('v17_admin_37','admin','Jail','Ins Gefängnis','J','jail',37),
('v17_admin_38','admin','Unjail','Aus Gefängnis','U','unjail',38),
('v17_admin_39','admin','Geld geben','Admin-Geld','G','givemoney',39),
('v17_admin_40','admin','Geld entfernen','Admin-Geld','G','removemoney',40),
('v17_admin_41','admin','Job setzen','Job vergeben','J','setjobadmin',41),
('v17_admin_42','admin','Zeit','Zeit setzen','Z','time',42),
('v17_admin_43','admin','Fahrzeug löschen','DV','F','dv',43),
('v17_crime_1','crime','Aktivitäten','Crime und neutral','A','aktivitaeten',1),
('v17_crime_2','crime','Aktivität','Aktivität starten','A','aktivitaet',2),
('v17_crime_3','crime','Heist-Plan','Heists planen','H','heistplan',3),
('v17_crime_4','crime','Bauplan','Heist-Baupläne','B','bauplan',4),
('v17_crime_5','crime','Territoriumskrieg','Gebiete kämpfen','T','territoriumskrieg',5),
('v17_crime_6','crime','Hehler Plus','Beute verkaufen','H','hehlerplus',6),
('v17_crime_7','crime','Hehler','Beute verkaufen','H','hehler',7),
('v17_crime_8','crime','Fluchtplan','Flucht vorbereiten','F','fluchtplan',8),
('v17_crime_9','crime','Gangsteuer','Gang-Steuer','G','gangsteuer',9),
('v17_crime_10','crime','Gang','Gang verwalten','G','gang',10),
('v17_crime_11','crime','Schwarzmarkt','Illegale Waren','S','schwarzmarkt',11),
('v17_crime_12','crime','Geldwäsche','Markiertes Geld waschen','G','geldwaesche',12),
('v17_crime_13','crime','Bestechung','Beamte bestechen','B','bestechung',13),
('v17_crime_14','crime','Geisel','Geisel nehmen','G','geisel',14),
('v17_crime_15','crime','Casino','Casino light, nur Spielgeld','C','casino',15),
('v17_crime_16','crime','Lotterie','Lose kaufen','L','lotterie',16),
('v17_stadt_1','stadt','Stadt','Eisenach Übersicht','S','stadt',1),
('v17_stadt_2','stadt','Gotha','Zweite Stadt','G','gotha',2),
('v17_stadt_3','stadt','Orte','Alle Orte und Blips','O','orte',3),
('v17_stadt_4','stadt','Verbindung','Bus, Taxi, Bahn','V','verbindung',4),
('v17_stadt_5','stadt','Stadtleben','Events, Hotel, Gericht','S','stadtleben',5),
('v17_stadt_6','stadt','Veranstaltung','Events ansehen','V','veranstaltung',6),
('v17_stadt_7','stadt','Tourismus','Führungen, Wartburg','T','tourismus',7),
('v17_stadt_8','stadt','Hotel','Zimmer mieten','H','hotel',8),
('v17_stadt_9','stadt','Saison','Saison-Events','S','saison',9),
('v17_stadt_10','stadt','Weihnachtsmarkt','Stände und Deko','W','weihnachtsmarkt',10),
('v17_stadt_11','stadt','Marktplatz','Kaufen und verkaufen','M','marktplatz',11),
('v17_stadt_12','stadt','Marktstand','Eigener Stand','M','marktstand',12),
('v17_stadt_13','stadt','Auktion','Auktionen','A','auktion',13),
('v17_stadt_14','stadt','Flohmarkt','Flohmarkt','F','flohmarkt',14),
('v17_stadt_15','stadt','Kleinanzeigen','Anzeigen','K','kleinanzeigen',15),
('v17_stadt_16','stadt','Stadtnachrichten','News lesen','S','news',16),
('v17_stadt_17','stadt','Presse','Eisenach Presse','P','news',17),
('v17_stadt_18','stadt','Makler','Immobilien Eisenach','M','makler',18),
('v17_stadt_19','stadt','Speisekarte','Gastronomie','S','speisekarte',19),
('v17_stadt_20','stadt','Bestellen','Essen bestellen','B','bestellen',20),
('v17_stadt_21','stadt','Kleidung','Kleidungsladen','K','kleidung',21),
('v17_stadt_22','stadt','Aussehen','Charakter gestalten','A','aussehen',22),
('v17_stadt_23','stadt','NPCs','NPCs und Quests','N','npc',23),
('v17_stadt_24','stadt','Quests','Quest-Liste','Q','quests',24),
('v17_stadt_25','stadt','Zielpunkte','Wegpunkte','Z','zielpunkte',25),
('v17_stadt_26','stadt','Wetter','Wetter Eisenach','W','wetter',26),
('v17_freizeit_1','freizeit','Freizeit','Verein, Turnier, Garten','F','freizeit',1),
('v17_freizeit_2','freizeit','Verein','Vereine','V','verein',2),
('v17_freizeit_3','freizeit','Sportturnier','Turniere','S','sportturnier',3),
('v17_freizeit_4','freizeit','Sammlung','Sammlungen','S','sammlung',4),
('v17_freizeit_5','freizeit','Hobby','Hobbys','H','hobby',5),
('v17_freizeit_6','freizeit','Garten Plus','Pflanzen und ernten','G','gartenplus',6),
('v17_freizeit_7','freizeit','Garten','Gartenbau','G','garten',7),
('v17_freizeit_8','freizeit','Haustier','Haustiere','H','haustier',8),
('v17_freizeit_9','freizeit','Erfolge','Erfolgspunkte','E','erfolge',9),
('v17_freizeit_10','freizeit','Tagesaufgaben','Tägliche Aufgaben','T','tagesaufgaben',10),
('v17_freizeit_11','freizeit','Dating','Dating-App','D','dating',11),
('v17_freizeit_12','freizeit','Casino','Casino light','C','casino',12),
('v17_freizeit_13','freizeit','Lotterie','Lose','L','lotterie',13),
('v17_freizeit_14','freizeit','Flohmarkt','Flohmarkt','F','flohmarkt',14),
('v17_inventar_1','inventar','Inventar','Items mit Bildern','I','inventar',1),
('v17_inventar_2','inventar','Alle Items','Itemliste mit Suche','A','items',2),
('v17_inventar_3','inventar','Item-Info','Item Details','I','iteminfo',3),
('v17_inventar_4','inventar','Essen','Essen benutzen','E','essen',4),
('v17_inventar_5','inventar','Trinken','Trinken benutzen','T','trinken',5),
('v17_inventar_6','inventar','Lager','Lager öffnen','L','lager',6),
('v17_inventar_7','inventar','Hauslager','Hauslager','H','hauslager',7),
('v17_inventar_8','inventar','Crafting','Herstellen','C','crafting',8),
('v17_inventar_9','inventar','Werkbank','Crafting-Baum','W','craftingbaum',9),
('v17_charakter_1','charakter','Charakter','Profil und Ausweis','C','charakter',1),
('v17_charakter_2','charakter','Charakter-Info','Details ansehen','C','charakterinfo',2),
('v17_charakter_3','charakter','Aussehen','Gestalten','A','aussehen',3),
('v17_charakter_4','charakter','Outfit','Outfits wechseln','O','outfit',4),
('v17_charakter_5','charakter','Kleidung','Kleidungsladen','K','kleidung',5),
('v17_charakter_6','charakter','Lizenzen','Führerschein und Co.','L','lizenzen',6),
('v17_charakter_7','charakter','Skills','Fähigkeiten','S','skills',7),
('v17_charakter_8','charakter','HUD','HUD ein/aus','H','hud',8),
('v17_charakter_9','charakter','HUD-Info','HUD Hilfe','H','hudinfo',9),
('v17_charakter_10','charakter','Schufa','Score ansehen','S','schufa',10),
('v17_charakter_11','charakter','Schulden','Schulden ansehen','S','schulden',11),
('v17_charakter_12','charakter','Erfolge','Erfolgspunkte','E','erfolge',12),
('v17_emotes_1','emotes','Animationen','Emotes und Props','A','emote',1),
('v17_emotes_2','emotes','Emote stoppen','Animation beenden','E','emotestop',2)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_targets (target_key,loc_key,category,label,radius) VALUES
('menu_polizei','polizei','polizei','Polizei-Menü öffnen',3.0),
('menu_klinikum','klinikum','rettung','Rettung-Menü öffnen',3.0),
('menu_rathaus','rathaus','stadt','Stadt-Menü öffnen',3.0),
('menu_jobcenter','jobcenter','job','Job-Menü öffnen',3.0),
('menu_handyladen','handyladen','handy','Handy-Menü öffnen',3.0),
('menu_autohaus','autohaus','fahrzeug','Fahrzeug-Menü öffnen',3.0),
('menu_makler','makler','haus','Haus-Menü öffnen',3.0),
('menu_bahnhof','bahnhof','stadt','Stadt-Menü öffnen',3.0)
ON DUPLICATE KEY UPDATE loc_key=VALUES(loc_key),category=VALUES(category),label=VALUES(label),radius=VALUES(radius),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v17x_1','admin','Admin-Notiz','Notiz schreiben','A','adminnotiz',91),
('v17x_2','handy','Apps','Handy-Apps','A','apps',92),
('v17x_3','polizei','Asservatenkammer','Asservate','A','asservaten',93),
('v17x_4','job','Auftrag','Jobangebote','A','auftrag',94),
('v17x_5','crime','Bestechen','Beamte bestechen','B','bestechen',95),
('v17x_6','fraktion','Einstellen','Mitglied einstellen','E','einstellen',96),
('v17x_7','fraktion','Entlassen','Mitglied entlassen','E','entlassen',97),
('v17x_8','job','Kündigen','Job kündigen','K','kuendigen',98),
('v17x_9','polizei','Festnehmen','Spieler festnehmen','F','festnehmen',99),
('v17x_10','handy','Handy öffnen','Taste I','H','handy',100),
('v17x_11','stadt','Kleinanzeige','Anzeige aufgeben','K','kleinanzeige',101),
('v17x_12','haupt','Notruf','110/112 wählen','N','notruf',102),
('v17x_13','stadt','NPC-Frage','NPC fragen','N','npcfrage',103),
('v17x_14','handy','Posteingang','Nachrichten','P','posteingang',104),
('v17x_15','job','Produktion','Produktionskette','P','produktion',105),
('v17x_16','fraktion','Rang','Rang vergeben','R','rang',106),
('v17x_17','bank','Rechnung stellen','Rechnung ausstellen','R','rechnung',107),
('v17x_18','haupt','Report','Team melden','R','report',108),
('v17x_19','rettung','Rettung','Rettungsdienst','R','rettung',109),
('v17x_20','job','Trinkgeld','Trinkgeld geben','T','trinkgeld',110),
('v17x_21','job','Wartburg-Coin','Mining-Stand','W','wartburgcoin',111),
('v17x_22','haupt','Menü-Suche','Funktion suchen','M','menuesuche',112),
('v17x_23','favoriten','Favoriten','Meine Favoriten','F','favoriten',113),
('v17x_24','verlauf','Verlauf','Zuletzt genutzt','V','menueverlauf',114)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('menu_key','F1','string','Hauptmenue Taste'),('menu_history_limit','30','number','Menue-Verlauf Eintraege je Spieler'),
('menu_search_enabled','1','number','Menue-Suche aktiv 1/0'),('menu_target_enabled','1','number','Menue ox_target/E aktiv 1/0')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_migrations (`version`) VALUES ('22_v17_menues_ueberall')
ON DUPLICATE KEY UPDATE version=VALUES(version);

-- v18 Start & Hilfe: Tutorial, Hilfe-Center, Einstellungen, Feedback, Spielzeit/Tagesbonus
-- Selbst gefundene Luecke: kein Onboarding/Hilfe-Center/Einstellungen/Feedback vorhanden.
CREATE TABLE IF NOT EXISTS `rp_tutorial_steps` (`step_key` VARCHAR(64) NOT NULL, `title` VARCHAR(128) NOT NULL, `description` VARCHAR(255) NOT NULL DEFAULT '', `command_hint` VARCHAR(128) NOT NULL DEFAULT '', `reward` INT NOT NULL DEFAULT 0, `sort_order` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`step_key`), KEY `idx_tutorial_sort` (`active`,`sort_order`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_tutorial_progress` (`citizenid` VARCHAR(32) NOT NULL, `step_key` VARCHAR(64) NOT NULL, `completed_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`citizenid`,`step_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_help_articles` (`article_key` VARCHAR(64) NOT NULL, `category` VARCHAR(64) NOT NULL, `title` VARCHAR(128) NOT NULL, `body` VARCHAR(500) NOT NULL, `command_hint` VARCHAR(128) NOT NULL DEFAULT '', `sort_order` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`article_key`), KEY `idx_help_cat` (`category`,`active`,`sort_order`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_player_setting_defs` (`setting_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `default_value` VARCHAR(64) NOT NULL, `allowed_values` VARCHAR(255) NOT NULL, `sort_order` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`setting_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_player_settings` (`citizenid` VARCHAR(32) NOT NULL, `setting_key` VARCHAR(64) NOT NULL, `value` VARCHAR(64) NOT NULL, `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, PRIMARY KEY (`citizenid`,`setting_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_feedback` (`id` INT UNSIGNED NOT NULL AUTO_INCREMENT, `citizenid` VARCHAR(32) NOT NULL, `category` VARCHAR(32) NOT NULL DEFAULT 'feedback', `message` VARCHAR(500) NOT NULL, `status` VARCHAR(16) NOT NULL DEFAULT 'offen', `handled_by` VARCHAR(32) NULL, `handled_at` TIMESTAMP NULL, `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`id`), KEY `idx_feedback_status` (`status`,`created_at`), KEY `idx_feedback_cid` (`citizenid`,`created_at`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_playtime_rewards` (`reward_key` VARCHAR(64) NOT NULL, `label` VARCHAR(128) NOT NULL, `minutes_required` INT NOT NULL DEFAULT 0, `reward` INT NOT NULL DEFAULT 0, `active` TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (`reward_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_playtime_claims` (`citizenid` VARCHAR(32) NOT NULL, `reward_key` VARCHAR(64) NOT NULL, `claimed_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (`citizenid`,`reward_key`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS `rp_daily_bonus` (`citizenid` VARCHAR(32) NOT NULL, `last_claim` DATE NOT NULL, `streak` INT NOT NULL DEFAULT 1, `total_claims` INT NOT NULL DEFAULT 1, PRIMARY KEY (`citizenid`)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_tutorial_steps (step_key,title,description,command_hint,reward,sort_order) VALUES
('willkommen','Willkommen in Eisenach','Startmenue oeffnen und Stadt kennenlernen','/startmenu',50,1),
('charakter','Charakter ansehen','Profil, Ausweis und Schufa pruefen','/charakter',50,2),
('handy','Handy und SIM','Handy mit Taste I, SIM im Handyladen kaufen','/handyladen',75,3),
('konto','Konto und EC-Karte','Sparkasse: Konto, EC-Karte mit PIN','/konto',75,4),
('jobcenter','Job finden','Jobcenter-Job direkt annehmen oder Fraktion bewerben','/jobcenter',100,5),
('dienst','Erste Schicht','Dienst starten und Aufgabe machen','/dienst',100,6),
('stadt','Stadt erkunden','Eisenach und Gotha, Orte und Verbindungen','/stadt',75,7),
('haus','Haus ansehen','Alle Haeuser kaufbar, Liste ansehen','/haeuserliste',75,8),
('notruf','Notruf kennen','110 Polizei, 112 Rettung/Feuerwehr, NPC-Zeugen rufen auch an','/notruf',50,9),
('menue','Hauptmenue F1','Alle Funktionen mit Suche und Favoriten','F1',50,10)
ON DUPLICATE KEY UPDATE title=VALUES(title),description=VALUES(description),command_hint=VALUES(command_hint),reward=VALUES(reward),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_help_articles (article_key,category,title,body,command_hint,sort_order) VALUES
('start','start','Erste Schritte','Tutorial der Reihe nach machen, jede Stufe gibt Spielgeld aufs Konto.','/tutorial',1),
('menue','start','Hauptmenue F1','Alle Funktionen per Menue: Suche, Favoriten mit Stern, Verlauf, Direkt-Menues je Bereich.','F1',2),
('job','job','Job bekommen','Jobcenter-Jobs direkt annehmen. Polizei, Rettung, Feuerwehr, Gericht, Makler und Presse nur per Bewerbung.','/jobcenter /fraktion',3),
('gehalt','job','Gehalt und Dienst','Dienst starten, Aufgaben machen, Gehalt alle 15 Minuten aufs Konto.','/dienst /arbeit',4),
('handy','handy','Handy und SIM','Handy Taste I. Ohne SIM keine Anrufe/SMS, Notruf 110/112 geht immer. Prepaid oder Vertrag im Handyladen.','/handyladen /sim',5),
('notruf','notruf','Notruf 110/112','110 Polizei-Leitstelle, 112 Rettung und Feuerwehr. Spieler als Leitstelle erhalten Anrufe, NPC-Zeugen melden Straftaten.','/notruf /sos',6),
('bank','bank','Bank und Bezahlen','EC-Karte mit PIN, Kreditkarte, PayPal und Klarna nur Ingame-Konten, kein echtes Geld.','/konto /eckarte',7),
('schufa','bank','Schulden und Schufa','Score 0-1000. Schlechter Score blockiert Klarna, Kredit, Handyvertrag und Hausfinanzierung.','/schufa /schulden',8),
('haus','haus','Haus kaufen','Alle 120 Haeuser kaufbar, auch Kaufanfrage an jedem Wohnhaus. Lager, Kleiderschrank, Moebel, Mitbewohner.','/haeuserliste /hauskauf',9),
('auto','fahrzeug','Auto und Garage','Autohaus kaufen, Garage, Schluessel teilen, Tuning nur Mechaniker im Dienst, TUEV und Versicherung.','/fahrzeugmenu',10),
('polizei','fraktion','Polizei','Leitstelle 110, MDT-Akte, Kontrolle, Festnahme, Beweise, Gericht.','/polizeimenu /mdt',11),
('feuerwehr','fraktion','Feuerwehr und Rettung','E57-Sirene nur Feuerwehr in ganzer Stadt, Divera-Melder fuer Feuerwehr und Rettung.','/feuerwehrmenu /melder',12),
('gotha','stadt','Gotha und Orte','Zweite Stadt Gotha plus Waltershausen, Bad Salzungen, Ruhla, Wutha-Farnroda. Bus, Taxi und Bahn.','/stadt /verbindung',13),
('crime','crime','Crime und Zeugen','Bank-/Juwelenraub und mehr nur Spielgeld. NPC-Zeugen rufen die Polizei, Maske hilft etwas.','/crimemenu',14),
('mining','job','Mining nur Spielgeld','Wartburg-Coin ist fiktiv. Kein echtes Bitcoin, kein Mining auf Spieler-PCs.','/mining',15),
('feedback','start','Feedback und Bugs','Feedback oder Bug ans Team melden, Team sieht die Liste.','/feedback TEXT /bugmelden TEXT',16),
('bonus','start','Tages- und Spielzeitbonus','Einmal pro Tag Tagesbonus, Spielzeit-Meilensteine einmal abholen, nur Spielgeld.','/tagesbonus /spielzeit',17),
('einstellungen','start','Einstellungen','HUD, Hinweise, Sounds und Menue-Farbe selbst einstellen.','/einstellungen',18)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),body=VALUES(body),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_player_setting_defs (setting_key,label,default_value,allowed_values,sort_order) VALUES
('hud','HUD anzeigen','an','an,aus',1),
('hinweise','Hinweise anzeigen','an','an,aus',2),
('sounds','Sounds','an','an,aus',3),
('menue_farbe','Menue-Farbe','orange','orange,gruen,gold,blau',4),
('hud_groesse','HUD-Groesse','klein','klein,mittel,gross',5),
('chat','Chat anzeigen','an','an,aus',6)
ON DUPLICATE KEY UPDATE label=VALUES(label),default_value=VALUES(default_value),allowed_values=VALUES(allowed_values),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_playtime_rewards (reward_key,label,minutes_required,reward) VALUES
('spielzeit_1h','1 Stunde Eisenach RP',60,100),
('spielzeit_5h','5 Stunden Eisenach RP',300,300),
('spielzeit_10h','10 Stunden Eisenach RP',600,600),
('spielzeit_25h','25 Stunden Eisenach RP',1500,1500),
('spielzeit_50h','50 Stunden Eisenach RP',3000,3000),
('spielzeit_100h','100 Stunden Eisenach RP',7500,7500)
ON DUPLICATE KEY UPDATE label=VALUES(label),minutes_required=VALUES(minutes_required),reward=VALUES(reward),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('feedback_per_hour','3','number','Feedback/Bug Meldungen pro Spieler und Stunde'),
('daily_bonus_base','100','number','Tagesbonus Grundbetrag Spielgeld'),
('daily_bonus_per_streak_day','10','number','Tagesbonus extra je Streak-Tag Spielgeld'),
('daily_bonus_cap','300','number','Tagesbonus Maximum Spielgeld'),
('tutorial_enabled','1','number','Tutorial Erste Schritte aktiv 1/0')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('stadtplan_eisenach','Stadtplan Eisenach','Plan von Eisenach und Gotha, Orte mit /stadt.','stadt',50,15,5,'stadtplan_eisenach.svg',1,1),
('willkommensheft','Willkommensheft','Erste Schritte in Eisenach RP, /tutorial.','stadt',100,0,0,'willkommensheft.svg',1,1),
('spielzeit_medaille','Spielzeit-Medaille','Meilenstein fuer Spielzeit in Eisenach RP.','freizeit',100,0,50,'spielzeit_medaille.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('hilfe','Hilfe-Center','fa-solid fa-circle-question','/hilfecenter',16),
('start','Erste Schritte','fa-solid fa-flag','/tutorial',17)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v18_haupt_1','haupt','Startmenue','Willkommen, Tutorial, Bonus','S','startmenu',201),
('v18_haupt_2','haupt','Erste Schritte','Tutorial mit Belohnung','E','tutorial',202),
('v18_haupt_3','haupt','Hilfe-Center','Anleitungen und Suche','H','hilfecenter',203),
('v18_haupt_4','haupt','Tagesbonus','Einmal pro Tag Spielgeld','T','tagesbonus',204),
('v18_haupt_5','haupt','Spielzeit','Meilensteine und Bonus','S','spielzeit',205),
('v18_charakter_1','charakter','Einstellungen','HUD, Sounds, Menue-Farbe','E','einstellungen',201),
('v18_haupt_6','haupt','Feedback','Feedback ans Team','F','feedback',206),
('v18_haupt_7','haupt','Bug melden','Bug ans Team melden','B','bugmelden',207),
('v18_admin_1','admin','Feedback-Liste','Offene Meldungen Team','F','feedbackliste',201)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('spieler','start_hilfe','resources/[spieler]/start_hilfe',51)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('23_v18_start_hilfe')
ON DUPLICATE KEY UPDATE version=VALUES(version);


-- ============================================================
-- v19 Stadt-Dynamik (selbst Arbeit gesucht, ohne UE5, nur FiveM)
-- Wetterwechsel/Vorhersage, Verkehrslage, dynamische Marktpreise,
-- Preisalarm. Alles SQL, Menues dunkelblau-schwarz/orange.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_weather_types (
    weather_key VARCHAR(32) NOT NULL, label VARCHAR(64) NOT NULL,
    gta_weather VARCHAR(32) NOT NULL, temperature INT NOT NULL DEFAULT 15,
    wind_kmh INT UNSIGNED NOT NULL DEFAULT 10, rain_chance INT UNSIGNED NOT NULL DEFAULT 0,
    weight INT UNSIGNED NOT NULL DEFAULT 10, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1, PRIMARY KEY (weather_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_traffic_levels (
    traffic_key VARCHAR(32) NOT NULL, traffic_label VARCHAR(64) NOT NULL,
    traffic_vehicle DECIMAL(4,2) NOT NULL DEFAULT 0.80,
    traffic_ped DECIMAL(4,2) NOT NULL DEFAULT 0.80,
    sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (traffic_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_city_state (
    id INT UNSIGNED NOT NULL, weather_key VARCHAR(32) NOT NULL,
    traffic_label VARCHAR(64) NOT NULL DEFAULT 'normal',
    traffic_vehicle DECIMAL(4,2) NOT NULL DEFAULT 0.80,
    traffic_ped DECIMAL(4,2) NOT NULL DEFAULT 0.80,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_city_state_log (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, weather_key VARCHAR(32) NOT NULL,
    traffic_label VARCHAR(64) NOT NULL, manual TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_city_log_time (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_weather_forecast (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT, slot_label VARCHAR(64) NOT NULL,
    weather_key VARCHAR(32) NOT NULL, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), UNIQUE KEY uq_forecast_slot (slot_label)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_dynamic_prices (
    item_key VARCHAR(64) NOT NULL, base_price DECIMAL(12,2) NOT NULL,
    current_price DECIMAL(12,2) NOT NULL, trend_percent INT NOT NULL DEFAULT 0,
    demand_label VARCHAR(32) NOT NULL DEFAULT 'normal',
    active TINYINT(1) NOT NULL DEFAULT 1,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (item_key), KEY idx_dynamic_trend (active, trend_percent)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_price_alarms (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    item_key VARCHAR(64) NOT NULL, target_price DECIMAL(12,2) NOT NULL,
    active TINYINT(1) NOT NULL DEFAULT 1, notified_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_price_alarm_player (citizenid, active),
    KEY idx_price_alarm_item (item_key, active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_weather_types (weather_key,label,gta_weather,temperature,wind_kmh,rain_chance,weight,sort_order) VALUES
('sonnig','Sonnig','EXTRASUNNY',24,8,0,22,1),
('klar','Klar','CLEAR',19,10,5,24,2),
('bewoelkt','Bewoelkt','CLOUDS',15,14,15,20,3),
('nebel','Nebel','FOGGY',9,6,20,8,4),
('regen','Regen','RAIN',11,22,85,14,5),
('gewitter','Gewitter','THUNDER',16,38,95,5,6),
('schnee','Schnee','SNOWLIGHT',0,16,70,4,7),
('smog','Trueb','SMOG',17,12,10,3,8)
ON DUPLICATE KEY UPDATE label=VALUES(label),gta_weather=VALUES(gta_weather),temperature=VALUES(temperature),wind_kmh=VALUES(wind_kmh),rain_chance=VALUES(rain_chance),weight=VALUES(weight),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_traffic_levels (traffic_key,traffic_label,traffic_vehicle,traffic_ped,sort_order) VALUES
('ruhig','ruhig',0.45,0.50,1),('normal','normal',0.80,0.80,2),
('belebt','belebt',1.00,1.00,3),('stosszeit','Stosszeit',1.20,1.10,4)
ON DUPLICATE KEY UPDATE traffic_label=VALUES(traffic_label),traffic_vehicle=VALUES(traffic_vehicle),traffic_ped=VALUES(traffic_ped),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_city_state (id,weather_key,traffic_label,traffic_vehicle,traffic_ped) VALUES
(1,'klar','normal',0.80,0.80)
ON DUPLICATE KEY UPDATE id=VALUES(id);
INSERT INTO rp_weather_forecast (slot_label,weather_key,sort_order) VALUES
('Jetzt','klar',1),('In 30 Minuten','bewoelkt',2),('In 1 Stunde','sonnig',3),
('Heute Abend','regen',4),('Morgen frueh','nebel',5),('Morgen Mittag','klar',6)
ON DUPLICATE KEY UPDATE sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_dynamic_prices (item_key,base_price,current_price,trend_percent,demand_label)
SELECT item_key, price, price, 0, 'normal' FROM rp_items
WHERE active = 1 AND price > 0 AND item_key IN
('kaffee','wasser','broetchen','energydrink','schokoriegel','bratwurst','fisch','verband','werkzeug','zeitung')
ON DUPLICATE KEY UPDATE base_price=VALUES(base_price),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('city_dynamics_enabled','1','number','Stadt-Dynamik Wetter/Preise aktiv 1/0'),
('city_dynamics_interval_minutes','30','number','Minuten bis Wetterwechsel und Preisupdate'),
('dynamic_price_max_change_percent','8','number','Max. Preisaenderung je Update in Prozent'),
('dynamic_price_min_percent','60','number','Dynamischer Preis mindestens Prozent vom Basispreis'),
('dynamic_price_max_percent','160','number','Dynamischer Preis hoechstens Prozent vom Basispreis'),
('price_alarm_limit','10','number','Aktive Preisalarme je Spieler')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('wetterstation','Wetterstation','Wetter und Vorhersage mit /stadtwetter.','stadt',2500,250,60,'wetterstation.svg',0,1),
('marktpreis_tafel','Marktpreis-Tafel','Dynamische Preise mit /marktpreise.','stadt',800,80,20,'marktpreis_tafel.svg',0,1),
('preisalarm_glocke','Preisalarm-Glocke','Preisalarm setzen mit /preisalarm.','stadt',200,40,10,'preisalarm_glocke.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('stadtlage','Stadtlage','fa-solid fa-cloud-sun','/stadtlage',18),
('marktpreise','Marktpreise','fa-solid fa-chart-line','/marktpreise',19)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v19_stadt_1','stadt','Stadtlage','Wetter, Verkehr, Preise','S','stadtlage',301),
('v19_stadt_2','stadt','Wettervorhersage','Eisenach und Gotha','W','stadtwetter',302),
('v19_stadt_3','stadt','Verkehrslage','Eisenach und Gotha','V','verkehrslage',303),
('v19_stadt_4','stadt','Dynamische Marktpreise','Nachfrage und Trend','M','marktpreise',304),
('v19_haupt_1','haupt','Stadtlage','Wetter, Verkehr, Preise','S','stadtlage',301),
('v19_handy_1','handy','Marktpreise','Dynamische Preise','M','marktpreise',301),
('v19_handy_2','handy','Preisalarme','Meine Alarme ansehen','P','preisalarm liste',302),
('v19_admin_1','admin','Wetterwechsel','Neues Wetter wuerfeln','W','wetterwechsel',301),
('v19_admin_2','admin','Stadt-Update','Wetter und Preise neu','S','stadtupdate',302)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('core','stadt_dynamik','resources/[core]/stadt_dynamik',52)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('24_v19_stadt_dynamik')
ON DUPLICATE KEY UPDATE version=VALUES(version);


-- ============================================================
-- v20 Sozial Plus + Unwetter/Katastrophen (selbst Arbeit gesucht)
-- Freunde/Blockieren/Ruf/Status/Geschenke + Sturm bis Stromausfall,
-- Warnstufen, Sirenen/Handy-Warnung, Einsaetze, Sperren, Evakuierung.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_social_friends (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    requester_citizenid VARCHAR(64) NOT NULL, target_citizenid VARCHAR(64) NOT NULL,
    status VARCHAR(16) NOT NULL DEFAULT 'pending',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), UNIQUE KEY uq_social_friend_pair (requester_citizenid, target_citizenid),
    KEY idx_social_friend_target (target_citizenid, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_social_blocks (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    citizenid VARCHAR(64) NOT NULL, blocked_citizenid VARCHAR(64) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), UNIQUE KEY uq_social_block (citizenid, blocked_citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_social_reputation (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    from_citizenid VARCHAR(64) NOT NULL, to_citizenid VARCHAR(64) NOT NULL,
    points INT NOT NULL DEFAULT 1, reason VARCHAR(160) NOT NULL DEFAULT '',
    day_key DATE NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), UNIQUE KEY uq_social_rep_day (from_citizenid, to_citizenid, day_key),
    KEY idx_social_rep_to (to_citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_social_moods (
    mood_key VARCHAR(32) NOT NULL, label VARCHAR(80) NOT NULL,
    sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (mood_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_social_status (
    citizenid VARCHAR(64) NOT NULL, status_text VARCHAR(120) NOT NULL DEFAULT '',
    mood_key VARCHAR(32) NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_social_gifts (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    from_citizenid VARCHAR(64) NOT NULL, to_citizenid VARCHAR(64) NOT NULL,
    amount INT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_social_gift_to (to_citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_disaster_types (
    disaster_key VARCHAR(40) NOT NULL, label VARCHAR(80) NOT NULL,
    gta_weather VARCHAR(32) NOT NULL DEFAULT 'RAIN',
    warn_level TINYINT UNSIGNED NOT NULL DEFAULT 3,
    duration_minutes INT NOT NULL DEFAULT 30,
    wind_speed DECIMAL(6,2) NOT NULL DEFAULT 10.00,
    rain_level DECIMAL(4,2) NOT NULL DEFAULT 0.50,
    blackout TINYINT(1) NOT NULL DEFAULT 0,
    advice VARCHAR(255) NOT NULL DEFAULT '',
    sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (disaster_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_disaster_warn_levels (
    warn_level TINYINT UNSIGNED NOT NULL, label VARCHAR(80) NOT NULL,
    advice VARCHAR(255) NOT NULL DEFAULT '', active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (warn_level)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_disaster_events (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    disaster_key VARCHAR(40) NOT NULL, area VARCHAR(20) NOT NULL DEFAULT 'alle',
    warn_level TINYINT UNSIGNED NOT NULL DEFAULT 3,
    status VARCHAR(16) NOT NULL DEFAULT 'active',
    started_by VARCHAR(64) NOT NULL DEFAULT 'system',
    started_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ends_at TIMESTAMP NULL, ended_at TIMESTAMP NULL,
    PRIMARY KEY (id), KEY idx_disaster_status (status, id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_disaster_zones (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    label VARCHAR(120) NOT NULL, area VARCHAR(20) NOT NULL DEFAULT 'eisenach',
    kind VARCHAR(24) NOT NULL DEFAULT 'sperre',
    disaster_key VARCHAR(40) NULL,
    x FLOAT NOT NULL DEFAULT 0, y FLOAT NOT NULL DEFAULT 0, z FLOAT NOT NULL DEFAULT 0,
    radius FLOAT NOT NULL DEFAULT 100,
    sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (id), UNIQUE KEY uq_disaster_zone (label, area, kind)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_disaster_warnings (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, event_id BIGINT UNSIGNED NULL,
    warn_level TINYINT UNSIGNED NOT NULL DEFAULT 1, message VARCHAR(512) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_disaster_damage (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, event_id BIGINT UNSIGNED NULL,
    zone_label VARCHAR(255) NOT NULL, area VARCHAR(20) NOT NULL DEFAULT 'eisenach',
    damage_euro INT NOT NULL DEFAULT 0, repaired TINYINT(1) NOT NULL DEFAULT 0,
    reported_by VARCHAR(64) NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_disaster_damage_event (event_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_disaster_evacuees (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, event_id BIGINT UNSIGNED NOT NULL,
    citizenid VARCHAR(64) NOT NULL, zone_label VARCHAR(120) NOT NULL,
    safe_point VARCHAR(120) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_disaster_evac_event (event_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_social_moods (mood_key,label,sort_order) VALUES
('gut','Mir geht es gut',1),('muede','Muede von der Schicht',2),
('stress','Stressig heute',3),('frei','Frei und entspannt',4),
('arbeit','Am Arbeiten, bitte nicht stoeren',5),('hilfe','Brauche Hilfe',6),
('feiern','Am Feiern in Eisenach',7),('unterwegs','Unterwegs nach Gotha',8)
ON DUPLICATE KEY UPDATE label=VALUES(label),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_disaster_types (disaster_key,label,gta_weather,warn_level,duration_minutes,wind_speed,rain_level,blackout,advice,sort_order) VALUES
('sturm','Sturm','RAIN',3,30,28.00,0.60,0,'Lose Gegenstaende sichern, nicht unter Baeumen parken.',1),
('orkan','Orkan','THUNDER',5,45,45.00,0.90,1,'Zuhause bleiben, Fenster zu, Evakuierung beachten.',2),
('starkregen','Starkregen','RAIN',3,40,14.00,1.00,0,'Unterfuehrungen meiden, langsam fahren.',3),
('hagel','Hagel','THUNDER',4,25,20.00,0.80,0,'Fahrzeug unterstellen, nicht draussen bleiben.',4),
('gewitter','Starkes Gewitter','THUNDER',4,30,24.00,0.85,0,'Nicht unter Baeumen stehen, Wasser meiden.',5),
('schneechaos','Schneechaos','BLIZZARD',4,60,18.00,0.00,0,'Nur noetige Fahrten, Winterreifen, langsam fahren.',6),
('hochwasser','Hochwasser','RAIN',5,60,12.00,1.00,0,'Ufer und Keller meiden, Evakuierung beachten.',7),
('erdrutsch','Erdrutsch','CLOUDS',4,45,8.00,0.40,0,'Hanglagen und gesperrte Strassen meiden.',8),
('waldbrand','Waldbrand-Gefahr','EXTRASUNNY',4,45,16.00,0.00,0,'Kein offenes Feuer, Rauch sofort per 112 melden.',9),
('stromausfall','Stromausfall','CLEAR',3,40,6.00,0.00,1,'Taschenlampe nutzen, Ampeln als Kreuzung behandeln.',10)
ON DUPLICATE KEY UPDATE label=VALUES(label),gta_weather=VALUES(gta_weather),warn_level=VALUES(warn_level),duration_minutes=VALUES(duration_minutes),wind_speed=VALUES(wind_speed),rain_level=VALUES(rain_level),blackout=VALUES(blackout),advice=VALUES(advice),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_disaster_warn_levels (warn_level,label,advice) VALUES
(1,'Hinweis','Wetter beobachten, keine Gefahr.'),
(2,'Vorwarnung','Unwetter moeglich, Handy-Warnung beachten.'),
(3,'Warnung','Starkes Unwetter, draussen vorsichtig sein.'),
(4,'Unwetterwarnung','Gefahr fuer Personen und Gebaeude, Sperren beachten.'),
(5,'Katastrophenwarnung','Lebensgefahr moeglich, Sirenen beachten, Evakuierung folgen.')
ON DUPLICATE KEY UPDATE label=VALUES(label),advice=VALUES(advice),active=1;
INSERT INTO rp_disaster_zones (label,area,kind,disaster_key,x,y,z,radius,sort_order) VALUES
('Bahnhof Eisenach Unterfuehrung','eisenach','sperre','hochwasser',-285.0,-886.0,31.0,120,1),
('Rathausplatz Eisenach','eisenach','sperre',NULL,-545.0,-204.0,38.0,100,2),
('Wartburg Zufahrt','eisenach','sperre','erdrutsch',-1020.0,250.0,180.0,150,3),
('Opel-Werk Zufahrt','eisenach','sperre','sturm',720.0,-980.0,25.0,130,4),
('Helios Klinikum Gotha Zufahrt','gotha','sperre',NULL,340.0,-580.0,43.0,110,5),
('Schloss Friedenstein Zufahrt','gotha','sperre','waldbrand',-760.0,320.0,120.0,140,6),
('Sammelpunkt Rathaus Eisenach','eisenach','sammelpunkt',NULL,-545.0,-204.0,38.0,60,7),
('Sammelpunkt Hauptmarkt Gotha','gotha','sammelpunkt',NULL,-120.0,-640.0,36.0,60,8),
('Evakuierungszone Flussufer Eisenach','eisenach','evakuierung','hochwasser',-285.0,-886.0,31.0,180,9),
('Evakuierungszone Wald Gotha','gotha','evakuierung','waldbrand',-760.0,320.0,120.0,200,10)
ON DUPLICATE KEY UPDATE kind=VALUES(kind),disaster_key=VALUES(disaster_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('social_friend_limit','100','number','Maximale Freunde je Spieler'),
('social_gift_max','500','number','Max. Geschenk in Euro Spielgeld'),
('social_near_distance','10','number','Naehe in Metern fuer Ruf und Geschenk'),
('disaster_random_enabled','0','number','Zufalls-Unwetter automatisch 1/0'),
('disaster_random_chance_percent','2','number','Chance je Minute fuer Zufalls-Unwetter in Prozent'),
('disaster_damage_min','500','number','Mindestschaden je Zone in Euro Spielgeld'),
('disaster_damage_max','25000','number','Hoechstschaden je Zone in Euro Spielgeld')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('freundschaftsband','Freundschaftsband','Freunde verwalten mit /freunde.','sozial',50,25,5,'freundschaftsband.svg',1,1),
('ruf_stern','Ruf-Stern','Ruf ansehen mit /meinruf.','sozial',100,60,10,'ruf_stern.svg',1,1),
('geschenkbox','Geschenkbox','Geschenk geben mit /geschenk ID BETRAG.','sozial',500,80,15,'geschenkbox.svg',1,1),
('unwetter_sirene','Unwetter-Sirene','Warnlage mit /unwetterlage.','stadt',1500,300,60,'unwetter_sirene.svg',0,1),
('warnweste','Warnweste','Bei Unwetter und Evakuierung tragen.','stadt',400,45,10,'warnweste.svg',1,1),
('notfallrucksack','Notfallrucksack','Fuer Evakuierung und Katastrophen.','stadt',3000,180,40,'notfallrucksack.svg',0,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('sozial','Sozial','fa-solid fa-user-group','/sozial',20),
('unwetter','Unwetter-Warnung','fa-solid fa-triangle-exclamation','/unwetterlage',21)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v20_haupt_1','haupt','Sozial','Freunde, Ruf, Status','S','sozial',401),
('v20_haupt_2','haupt','Unwetter/Katastrophen','Warnlage und Sperren','U','unwetter',402),
('v20_charakter_1','charakter','Meine Freunde','Anfragen und Liste','F','freunde',401),
('v20_charakter_2','charakter','Mein Ruf','Bewertungen ansehen','R','meinruf',402),
('v20_charakter_3','charakter','Stimmung','Status und Stimmung','S','stimmung',403),
('v20_handy_1','handy','Sozial','Freunde und Ruf','S','sozial',401),
('v20_handy_2','handy','Unwetter-Warnung','Warnstufe und Sperren','U','unwetterlage',402),
('v20_stadt_1','stadt','Unwetterlage','Katastrophe aktiv?','U','unwetterlage',401),
('v20_stadt_2','stadt','Warnstufen','Stufen 1 bis 5','W','warnstufe',402),
('v20_stadt_3','stadt','Strassensperren','Gesperrte Gebiete','S','sperren',403),
('v20_stadt_4','stadt','Evakuierung','Zum Sammelpunkt','E','evakuieren',404),
('v20_admin_1','admin','Katastrophe starten','Admin: /katastrophe ART','K','katastrophe',401),
('v20_admin_2','admin','Katastrophe beenden','Entwarnung senden','K','katastropheende',402),
('v20_admin_3','admin','Unwetterwarnung','Sirene und Handy an alle','U','unwetterwarnung',403)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('spieler','sozial_plus','resources/[spieler]/sozial_plus',53),
('core','unwetter_katastrophen','resources/[core]/unwetter_katastrophen',54)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('25_v20_sozial_unwetter')
ON DUPLICATE KEY UPDATE version=VALUES(version);


-- ============================================================
-- v21 Buergeramt Plus (selbst Arbeit gesucht)
-- Dokumente, Termine, Verlust, Zeigen/Pruefen, Notfallkontakt.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_civil_offices (
    office_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    city_key VARCHAR(32) NOT NULL DEFAULT 'eisenach',
    x FLOAT NOT NULL DEFAULT 0, y FLOAT NOT NULL DEFAULT 0, z FLOAT NOT NULL DEFAULT 0,
    radius FLOAT NOT NULL DEFAULT 25, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (office_key), KEY idx_civil_office_city (city_key, active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_civil_document_types (
    document_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    description VARCHAR(255) NOT NULL DEFAULT '',
    fee INT NOT NULL DEFAULT 0, processing_minutes INT NOT NULL DEFAULT 10,
    validity_years INT NOT NULL DEFAULT 10, item_key VARCHAR(64) NOT NULL DEFAULT '',
    sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (document_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_civil_documents (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    document_key VARCHAR(48) NOT NULL, document_number VARCHAR(48) NOT NULL,
    status VARCHAR(24) NOT NULL DEFAULT 'beantragt',
    office_key VARCHAR(48) NOT NULL DEFAULT 'rathaus_eisenach',
    fee_paid INT NOT NULL DEFAULT 0,
    ready_at TIMESTAMP NULL, issued_at TIMESTAMP NULL, valid_until DATE NULL,
    lost_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), UNIQUE KEY uq_civil_document_number (document_number),
    KEY idx_civil_doc_player (citizenid, document_key, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_civil_appointments (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    document_key VARCHAR(48) NULL, office_key VARCHAR(48) NOT NULL DEFAULT 'rathaus_eisenach',
    appointment_at TIMESTAMP NOT NULL, status VARCHAR(24) NOT NULL DEFAULT 'offen',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_civil_appointment_player (citizenid, status, appointment_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_civil_emergency_contacts (
    citizenid VARCHAR(64) NOT NULL, contact_name VARCHAR(80) NOT NULL,
    contact_phone VARCHAR(24) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_civil_offices (office_key,label,city_key,x,y,z,radius,sort_order) VALUES
('rathaus_eisenach','Buergeramt Rathaus Eisenach','eisenach',-552,-190,38.2,25,1),
('rathaus_gotha','Buergeramt Rathaus Gotha','gotha',1935,3775,32.5,25,2)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_civil_document_types (document_key,label,description,fee,processing_minutes,validity_years,item_key,sort_order) VALUES
('personalausweis','Personalausweis','Amtlicher Ausweis fuer Eisenach und Gotha.',37,10,10,'ausweis',1),
('vorlaeufiger_ausweis','Vorlaeufiger Personalausweis','Schneller Ersatz bei Verlust.',10,2,1,'ausweis',2),
('reisepass','Reisepass','Fuer Reisen ausserhalb der Stadt.',70,20,10,'reisepass',3),
('meldebescheinigung','Meldebescheinigung','Nachweis deines Wohnsitzes.',10,2,1,'meldebescheinigung',4),
('fuehrungszeugnis','Fuehrungszeugnis','Nachweis fuer Arbeitgeber und Behoerden.',13,15,1,'fuehrungszeugnis',5),
('geburtsurkunde','Geburtsurkunde','Urkunde aus dem Geburtenregister.',12,5,99,'geburtsurkunde',6)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),fee=VALUES(fee),processing_minutes=VALUES(processing_minutes),validity_years=VALUES(validity_years),item_key=VALUES(item_key),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('civil_office_distance','25','number','Naehe zum Buergeramt in Metern'),
('civil_show_distance','10','number','Naehe zum Dokument zeigen/pruefen in Metern'),
('civil_appointment_slot_minutes','30','number','Minuten bis zum naechsten Buergeramt-Termin')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('reisepass','Reisepass','Vom Buergeramt ausgestellt, /dokumente.','dokumente',60,0,0,'reisepass.svg',0,1),
('meldebescheinigung','Meldebescheinigung','Wohnsitznachweis vom Buergeramt.','dokumente',20,0,0,'meldebescheinigung.svg',1,1),
('fuehrungszeugnis','Fuehrungszeugnis','Vom Buergeramt ausgestellt.','dokumente',20,0,0,'fuehrungszeugnis.svg',1,1),
('geburtsurkunde','Geburtsurkunde','Urkunde vom Buergeramt.','dokumente',20,0,0,'geburtsurkunde.svg',1,1),
('terminzettel_buergeramt','Terminzettel Buergeramt','Dein Termin beim Buergeramt, /buergertermin.','dokumente',10,0,0,'terminzettel_buergeramt.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('buergeramt','Buergeramt','fa-solid fa-landmark','/buergeramt',22),
('dokumente','Meine Dokumente','fa-solid fa-id-card','/dokumente',23)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v21_haupt_1','haupt','Buergeramt','Dokumente und Termine','B','buergeramt',501),
('v21_stadt_1','stadt','Buergeramt','Rathaus Eisenach und Gotha','B','buergeramt',501),
('v21_stadt_2','stadt','Dokument beantragen','Ausweis, Reisepass und mehr','D','dokumentantrag',502),
('v21_stadt_3','stadt','Buergeramt-Termin','Termin buchen oder ansehen','T','buergertermin',503),
('v21_charakter_1','charakter','Meine Dokumente','Status und Gueltigkeit','D','dokumente',501),
('v21_charakter_2','charakter','Dokument zeigen','Spieler in der Naehe','D','dokumentzeigen',502),
('v21_charakter_3','charakter','Notfallkontakt','Name und Telefon','N','notfallkontakt',503),
('v21_handy_1','handy','Buergeramt','Dokumente und Termine','B','buergeramt',501),
('v21_handy_2','handy','Meine Dokumente','Status ansehen','D','dokumente',502),
('v21_polizei_1','polizei','Dokument pruefen','Spieler in der Naehe','D','dokumentpruefen',501)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('core','buergeramt_plus','resources/[core]/buergeramt_plus',55)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('26_v21_buergeramt_plus')
ON DUPLICATE KEY UPDATE version=VALUES(version);



-- ============================================================
-- v22 Bildung Plus (selbst Arbeit gesucht)
-- Kurse, Lektionen, Pruefung, Zertifikate, Bildungsausweis.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_education_places (
    place_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    city_key VARCHAR(32) NOT NULL DEFAULT 'eisenach',
    x FLOAT NOT NULL DEFAULT 0, y FLOAT NOT NULL DEFAULT 0, z FLOAT NOT NULL DEFAULT 0,
    radius FLOAT NOT NULL DEFAULT 25, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (place_key), KEY idx_education_place_city (city_key, active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_education_courses (
    course_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    description VARCHAR(255) NOT NULL DEFAULT '',
    category VARCHAR(48) NOT NULL DEFAULT 'allgemein',
    fee INT NOT NULL DEFAULT 0, lessons INT NOT NULL DEFAULT 5,
    exam_pass_percent INT NOT NULL DEFAULT 70, reward INT NOT NULL DEFAULT 0,
    place_label VARCHAR(120) NOT NULL DEFAULT 'Volkshochschule Eisenach / Gotha',
    sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (course_key), KEY idx_education_course_category (category, active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_education_enrollments (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    course_key VARCHAR(48) NOT NULL, status VARCHAR(24) NOT NULL DEFAULT 'eingeschrieben',
    lessons_done INT NOT NULL DEFAULT 0, exam_attempts INT NOT NULL DEFAULT 0,
    fee_paid INT NOT NULL DEFAULT 0,
    last_lesson_at TIMESTAMP NULL, last_exam_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_education_enroll_player (citizenid, status),
    KEY idx_education_enroll_course (course_key, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_education_certificates (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    course_key VARCHAR(48) NOT NULL, certificate_number VARCHAR(48) NOT NULL,
    grade TINYINT UNSIGNED NOT NULL DEFAULT 3, exam_attempts INT NOT NULL DEFAULT 1,
    issued_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), UNIQUE KEY uq_education_certificate_number (certificate_number),
    UNIQUE KEY uq_education_certificate_player_course (citizenid, course_key),
    KEY idx_education_certificate_player (citizenid)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_education_places (place_key,label,city_key,x,y,z,radius,sort_order) VALUES
('vhs_eisenach','Volkshochschule Eisenach','eisenach',-545,-204,38.2,25,1),
('vhs_gotha','Volkshochschule Gotha','gotha',1935,3775,32.5,25,2)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_education_courses (course_key,label,description,category,fee,lessons,exam_pass_percent,reward,place_label,sort_order) VALUES
('erste_hilfe','Erste Hilfe','Notfall, Verband, Wiederbelebung fuer Rettung und Alltag.','gesundheit',80,4,80,50,'Volkshochschule Eisenach / Gotha',1),
('stapler','Staplerschein','Sicher fahren und laden fuer Opel, Lager und Lieferung.','arbeit',250,5,70,100,'Volkshochschule Eisenach / Gotha',2),
('edv','EDV und Computer','Buero, Handy, Bank und sicheres Internet.','allgemein',120,5,75,60,'Volkshochschule Eisenach / Gotha',3),
('englisch','Englisch A2','Sprache fuer Tourismus, Presse und Handel.','sprache',180,6,70,80,'Volkshochschule Eisenach / Gotha',4),
('buchhaltung','Buchhaltung','Rechnungen, Steuer und Firma verstehen.','wirtschaft',300,6,65,150,'Volkshochschule Eisenach / Gotha',5),
('handwerk','Handwerk Grundlagen','Werkzeug, Sicherheit und Reparatur fuer Werkstatt und Haus.','arbeit',200,5,70,100,'Volkshochschule Eisenach / Gotha',6),
('gastronomie','Gastronomie Service','Service, Hygiene und Kasse fuer Shop und Events.','arbeit',150,4,75,70,'Volkshochschule Eisenach / Gotha',7),
('sicherheit','Sicherheit und Recht','Rechte, Pflichten und Deeskalation fuer Polizei und Gericht.','recht',220,6,65,120,'Volkshochschule Eisenach / Gotha',8)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),fee=VALUES(fee),lessons=VALUES(lessons),exam_pass_percent=VALUES(exam_pass_percent),reward=VALUES(reward),place_label=VALUES(place_label),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('education_place_distance','25','number','Naehe zum Kursort in Metern'),
('education_show_distance','10','number','Naehe zum Zertifikat zeigen in Metern'),
('education_max_active_courses','3','number','Maximale aktive Kurse je Spieler'),
('education_lesson_cooldown_minutes','5','number','Lernpause zwischen Lektionen in Minuten'),
('education_exam_cooldown_minutes','15','number','Pause zwischen Pruefungen in Minuten')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('kursheft','Kursheft','Deine Kurse und Lektionen, /meinekurse.','bildung',200,15,3,'kursheft.svg',1,1),
('zertifikat_bildung','Bildungszertifikat','Bestandener Kurs, /zertifikate.','bildung',50,0,0,'zertifikat_bildung.svg',1,1),
('bildungsausweis','Bildungsausweis','Ausweis der Volkshochschule Eisenach.','bildung',40,0,0,'bildungsausweis.svg',0,1),
('lerntab','Lerntablet','Lernen fuer Kurse, /bildung.','bildung',600,220,50,'lerntab.svg',0,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('bildung','Bildung','fa-solid fa-graduation-cap','/bildung',24),
('zertifikate','Zertifikate','fa-solid fa-certificate','/zertifikate',25)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v22_haupt_1','haupt','Bildung','Kurse und Zertifikate','B','bildung',601),
('v22_stadt_1','stadt','Bildung / Kurse','Volkshochschule Eisenach und Gotha','B','bildung',601),
('v22_stadt_2','stadt','Kurse ansehen','Einschreiben nur Spielgeld','K','kurse',602),
('v22_jobs_1','jobs','Bildung fuer Jobs','Stapler, Handwerk, Buchhaltung','B','kurse',601),
('v22_charakter_1','charakter','Meine Kurse','Fortschritt und Lektion','K','meinekurse',601),
('v22_charakter_2','charakter','Meine Zertifikate','Bestandene Kurse','Z','zertifikate',602),
('v22_handy_1','handy','Bildung','Kurse und Zertifikate','B','bildung',601),
('v22_handy_2','handy','Zertifikate','Meine Abschluesse','Z','zertifikate',602)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('core','bildung_plus','resources/[core]/bildung_plus',56)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('27_v22_bildung_plus')
ON DUPLICATE KEY UPDATE version=VALUES(version);



-- ============================================================
-- v23 Gesundheit Plus (Migration 28_v23_gesundheit_plus)
-- Arzttermin, Untersuchung, Impfung, Blutspende, Rezept,
-- Apotheke, Krankmeldung. Alles SQL, nur Spielgeld.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_health_places (
    place_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    city_key VARCHAR(48) NOT NULL DEFAULT 'eisenach',
    place_kind VARCHAR(24) NOT NULL DEFAULT 'klinik',
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    radius DOUBLE NOT NULL DEFAULT 30, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (place_key), KEY idx_health_place_kind (place_kind, active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_health_services (
    service_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    description VARCHAR(255) NOT NULL DEFAULT '',
    fee INT NOT NULL DEFAULT 0, wait_hours INT NOT NULL DEFAULT 24,
    place_label VARCHAR(120) NOT NULL DEFAULT 'Klinikum Eisenach / Gotha',
    sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (service_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_health_appointments (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    service_key VARCHAR(48) NOT NULL, status VARCHAR(24) NOT NULL DEFAULT 'gebucht',
    fee_paid INT NOT NULL DEFAULT 0, appointment_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_health_appointment_player (citizenid, status),
    KEY idx_health_appointment_time (appointment_at, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_health_records (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    record_type VARCHAR(32) NOT NULL, detail VARCHAR(255) NOT NULL DEFAULT '',
    place_label VARCHAR(120) NOT NULL DEFAULT '',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_health_record_player (citizenid, record_type, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_health_prescriptions (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    prescription_number VARCHAR(48) NOT NULL,
    status VARCHAR(24) NOT NULL DEFAULT 'gueltig',
    valid_until TIMESTAMP NULL, redeemed_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), UNIQUE KEY uq_health_prescription_number (prescription_number),
    KEY idx_health_prescription_player (citizenid, status, valid_until)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_health_places (place_key,label,city_key,place_kind,x,y,z,radius,sort_order) VALUES
('klinikum_eisenach','St. Georg Klinikum Eisenach','eisenach','klinik',295,-1446,29.9,35,1),
('klinikum_gotha','Helios Klinikum Gotha','gotha','klinik',1815,3648,34,35,2),
('apotheke_eisenach','Apotheke Eisenach','eisenach','apotheke',-545,-204,38.2,25,3),
('apotheke_gotha','Apotheke Gotha','gotha','apotheke',1935,3775,32.5,25,4)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),place_kind=VALUES(place_kind),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_health_services (service_key,label,description,fee,wait_hours,place_label,sort_order) VALUES
('vorsorge','Vorsorge-Untersuchung','Allgemeine Untersuchung und Beratung.',60,24,'Klinikum Eisenach / Gotha',1),
('zahnarzt','Zahnarzt','Kontrolle und Beratung.',50,48,'Klinikum Eisenach / Gotha',2),
('augenarzt','Augenarzt','Sehtest und Beratung.',45,48,'Klinikum Eisenach / Gotha',3),
('impfberatung','Impfberatung','Impfpass pruefen und Beratung.',20,12,'Klinikum Eisenach / Gotha',4),
('blutwerte','Blutwerte','Labor und Auswertung.',70,72,'Klinikum Eisenach / Gotha',5),
('ruecken','Ruecken / Physio','Ruecken pruefen und Uebungen.',55,48,'Klinikum Eisenach / Gotha',6)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),fee=VALUES(fee),wait_hours=VALUES(wait_hours),place_label=VALUES(place_label),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('health_place_distance','30','number','Naehe zu Klinikum/Apotheke in Metern'),
('health_show_distance','10','number','Naehe zum Gesundheitsakte zeigen in Metern'),
('health_max_open_appointments','3','number','Maximale offene Arzttermine je Spieler'),
('health_exam_fee','60','number','Untersuchung Gebuehr nur Spielgeld'),
('health_exam_cooldown_days','7','number','Pause zwischen Untersuchungen in Tagen'),
('health_vaccine_fee','25','number','Impfung Gebuehr nur Spielgeld'),
('health_vaccine_cooldown_days','30','number','Pause gleiche Impfung in Tagen'),
('health_blood_cooldown_days','14','number','Pause zwischen Blutspenden in Tagen'),
('health_blood_reward','40','number','Blutspende Aufwandsentschaedigung nur Spielgeld'),
('health_prescription_exam_days','14','number','Rezept nur nach Untersuchung innerhalb dieser Tage'),
('health_prescription_valid_days','7','number','Rezept Gueltigkeit in Tagen'),
('health_medicine_price','35','number','Medikament Preis nur Spielgeld'),
('health_sick_note_fee','20','number','Krankmeldung Gebuehr nur Spielgeld'),
('health_sick_note_max_days','5','number','Krankmeldung maximale Tage')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('termin_karte','Termin-Karte','Dein Arzttermin, /meinetermine.','gesundheit',30,0,0,'termin_karte.svg',1,1),
('gesundheitskarte','Gesundheitskarte','Karte fuer Klinikum und Apotheke, /gesundheit.','gesundheit',40,0,0,'gesundheitskarte.svg',0,1),
('impfpass','Impfpass','Deine Impfungen, /impfpass.','gesundheit',60,0,0,'impfpass.svg',0,1),
('blutspende_ausweis','Blutspende-Ausweis','Nachweis deiner Blutspende.','gesundheit',40,0,0,'blutspende_ausweis.svg',0,1),
('rezept','Rezept','Gueltiges Rezept fuer die Apotheke, /apotheke.','gesundheit',20,0,0,'rezept.svg',1,1),
('medikament','Medikament','Medikament aus der Apotheke.','gesundheit',150,35,5,'medikament.svg',1,1),
('krankmeldung','Krankmeldung','Krankmeldung fuer den Job.','gesundheit',30,0,0,'krankmeldung.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('gesundheit','Gesundheit','fa-solid fa-heart-pulse','/gesundheit',26),
('arzttermin','Arzttermin','fa-solid fa-calendar-check','/arzttermin',27)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v23_haupt_1','haupt','Gesundheit','Arzttermin, Impfung, Rezept','G','gesundheit',701),
('v23_stadt_1','stadt','Gesundheit / Klinikum','Eisenach und Gotha','G','gesundheit',701),
('v23_stadt_2','stadt','Arzttermin','Termin buchen nur Spielgeld','A','arzttermin',702),
('v23_stadt_3','stadt','Apotheke','Medikament mit Rezept','A','apotheke',703),
('v23_charakter_1','charakter','Meine Termine','Arzttermine ansehen','T','meinetermine',701),
('v23_charakter_2','charakter','Gesundheitsakte','Untersuchung und Impfungen','G','gesundheitsakte',702),
('v23_handy_1','handy','Gesundheit','Arzttermin und Rezept','G','gesundheit',701),
('v23_handy_2','handy','Impfpass','Meine Impfungen','I','impfpass',702)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('core','gesundheit_plus','resources/[core]/gesundheit_plus',57)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('28_v23_gesundheit_plus')
ON DUPLICATE KEY UPDATE version=VALUES(version);



-- ============================================================
-- v24 Umwelt Plus (Migration 29_v24_umwelt_plus)
-- Pfand, Sammeln, Recyclinghof, Sperrmuell, Stadtputz,
-- Muellmeldung. Alles SQL, Auszahlung nur Spielgeld.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_umwelt_places (
    place_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    city_key VARCHAR(48) NOT NULL DEFAULT 'eisenach',
    place_kind VARCHAR(24) NOT NULL DEFAULT 'sammelstelle',
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    radius DOUBLE NOT NULL DEFAULT 25, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (place_key), KEY idx_umwelt_place_kind (place_kind, active)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_umwelt_materials (
    material_key VARCHAR(48) NOT NULL, item_key VARCHAR(48) NOT NULL,
    label VARCHAR(120) NOT NULL, sell_price INT NOT NULL DEFAULT 0,
    weight INT NOT NULL DEFAULT 10, collectable TINYINT(1) NOT NULL DEFAULT 1,
    sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (material_key), UNIQUE KEY uq_umwelt_material_item (item_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_umwelt_log (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    action VARCHAR(32) NOT NULL, item_key VARCHAR(48) NOT NULL DEFAULT '',
    amount INT NOT NULL DEFAULT 0, earned INT NOT NULL DEFAULT 0,
    place_label VARCHAR(160) NOT NULL DEFAULT '',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_umwelt_log_player (citizenid, action, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_umwelt_sperrmuell (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    status VARCHAR(24) NOT NULL DEFAULT 'gebucht',
    fee_paid INT NOT NULL DEFAULT 0,
    place_label VARCHAR(160) NOT NULL DEFAULT '',
    pickup_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_umwelt_sperrmuell_player (citizenid, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_umwelt_levels (
    level_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    min_points INT NOT NULL DEFAULT 0, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (level_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_umwelt_places (place_key,label,city_key,place_kind,x,y,z,radius,sort_order) VALUES
('sammel_park_eisenach','Sammelstelle Stadtpark Eisenach','eisenach','sammelstelle',-545,-204,38.2,30,1),
('sammel_bahnhof_eisenach','Sammelstelle Bahnhof Eisenach','eisenach','sammelstelle',-335,-1560,27.5,30,2),
('sammel_markt_gotha','Sammelstelle Hauptmarkt Gotha','gotha','sammelstelle',1935,3775,32.5,30,3),
('sammel_bahnhof_gotha','Sammelstelle Bahnhof Gotha','gotha','sammelstelle',1815,3648,34,30,4),
('pfand_shop_eisenach','Pfandautomat Shop Eisenach','eisenach','pfandautomat',-545,-204,38.2,25,5),
('pfand_shop_gotha','Pfandautomat Shop Gotha','gotha','pfandautomat',1935,3775,32.5,25,6),
('recycling_eisenach','Recyclinghof Eisenach','eisenach','recyclinghof',-335,-1560,27.5,35,7),
('recycling_gotha','Recyclinghof Gotha','gotha','recyclinghof',1815,3648,34,35,8)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),place_kind=VALUES(place_kind),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_umwelt_materials (material_key,item_key,label,sell_price,weight,collectable,sort_order) VALUES
('pfandflasche','pfandflasche','Pfandflasche',1,40,1,1),
('altglas','altglas','Altglas',2,25,1,2),
('altpapier','altpapier','Altpapier',1,20,1,3),
('altmetall','altmetall','Altmetall',3,10,1,4),
('elektroschrott','elektroschrott','Elektroschrott',8,5,1,5)
ON DUPLICATE KEY UPDATE item_key=VALUES(item_key),label=VALUES(label),sell_price=VALUES(sell_price),weight=VALUES(weight),collectable=VALUES(collectable),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_umwelt_levels (level_key,label,min_points,sort_order) VALUES
('neuling','Umwelt-Neuling',0,1),
('freund','Umwelt-Freund',50,2),
('held','Umwelt-Held',200,3),
('profi','Umwelt-Profi Eisenach',500,4)
ON DUPLICATE KEY UPDATE label=VALUES(label),min_points=VALUES(min_points),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('umwelt_place_distance','25','number','Naehe zu Umwelt-Stationen in Metern'),
('umwelt_collect_cooldown_minutes','5','number','Pause zwischen Sammeln in Minuten'),
('umwelt_collect_max_amount','3','number','Maximal Wertstoffe je Sammeln'),
('umwelt_deposit_value','1','number','Pfand je Flasche nur Spielgeld'),
('umwelt_deposit_max','50','number','Maximal Pfandflaschen je Abgabe'),
('umwelt_sperrmuell_fee','30','number','Sperrmuell Gebuehr nur Spielgeld'),
('umwelt_sperrmuell_wait_days','3','number','Sperrmuell Wartezeit in Tagen'),
('umwelt_sperrmuell_max_open','1','number','Maximale offene Sperrmuell-Termine'),
('umwelt_cleanup_cooldown_minutes','60','number','Pause zwischen Stadtputz in Minuten'),
('umwelt_cleanup_reward','45','number','Stadtputz Belohnung nur Spielgeld'),
('umwelt_report_cooldown_minutes','30','number','Pause zwischen Muellmeldungen in Minuten')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('pfandflasche','Pfandflasche','Am Pfandautomat abgeben, /pfand.','umwelt',80,0,1,'pfandflasche.svg',1,1),
('altglas','Altglas','Am Recyclinghof verkaufen, /recycling.','umwelt',200,0,2,'altglas.svg',1,1),
('altpapier','Altpapier','Am Recyclinghof verkaufen, /recycling.','umwelt',150,0,1,'altpapier.svg',1,1),
('altmetall','Altmetall','Am Recyclinghof verkaufen, /recycling.','umwelt',400,0,3,'altmetall.svg',1,1),
('elektroschrott','Elektroschrott','Am Recyclinghof verkaufen, /recycling.','umwelt',600,0,8,'elektroschrott.svg',1,1),
('umweltpass','Umweltpass','Deine Umweltbilanz, /umweltbilanz.','umwelt',40,0,0,'umweltpass.svg',0,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('umwelt','Umwelt','fa-solid fa-leaf','/umwelt',28),
('umweltbilanz','Umweltbilanz','fa-solid fa-chart-simple','/umweltbilanz',29)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v24_haupt_1','haupt','Umwelt','Pfand, Recycling, Stadtputz','U','umwelt',801),
('v24_stadt_1','stadt','Umwelt / Recyclinghof','Eisenach und Gotha','U','umwelt',801),
('v24_stadt_2','stadt','Sammeln','Pfandflaschen und Wertstoffe','S','sammeln',802),
('v24_stadt_3','stadt','Pfandautomat','Flaschen abgeben Spielgeld','P','pfand',803),
('v24_stadt_4','stadt','Recyclinghof','Wertstoffe verkaufen','R','recycling',804),
('v24_charakter_1','charakter','Umweltbilanz','Punkte und Stufe','U','umweltbilanz',801),
('v24_handy_1','handy','Umwelt','Pfand und Recycling','U','umwelt',801),
('v24_handy_2','handy','Sperrmuell','Termin buchen und ansehen','S','sperrmuell',802)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('core','umwelt_plus','resources/[core]/umwelt_plus',58)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('29_v24_umwelt_plus')
ON DUPLICATE KEY UPDATE version=VALUES(version);



-- ============================================================
-- v24 Korrektur Gesundheit per Rettungsdienst-Spieler
-- (Migration 30_v24_gesundheit_rettungsdienst)
-- Keine automatische Behandlung, kein NPC-Arzt: Patient stellt
-- Anfrage, Rettungsdienst-Spieler im Dienst nimmt an/behandelt.
-- ============================================================
ALTER TABLE rp_health_appointments
    ADD COLUMN IF NOT EXISTS request_type VARCHAR(32) NOT NULL DEFAULT 'termin',
    ADD COLUMN IF NOT EXISTS note VARCHAR(255) NOT NULL DEFAULT '',
    ADD COLUMN IF NOT EXISTS medic_citizenid VARCHAR(64) NULL,
    ADD COLUMN IF NOT EXISTS dispatch_call_id BIGINT UNSIGNED NULL,
    ADD COLUMN IF NOT EXISTS accepted_at TIMESTAMP NULL,
    ADD COLUMN IF NOT EXISTS completed_at TIMESTAMP NULL;
CREATE TABLE IF NOT EXISTS rp_health_payments (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    appointment_id BIGINT UNSIGNED NOT NULL,
    patient_citizenid VARCHAR(64) NOT NULL,
    medic_citizenid VARCHAR(64) NOT NULL,
    amount INT NOT NULL DEFAULT 0,
    medic_amount INT NOT NULL DEFAULT 0,
    faction_amount INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_health_payment_medic (medic_citizenid, created_at),
    KEY idx_health_payment_appointment (appointment_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_health_faction_balance (
    faction_key VARCHAR(48) NOT NULL, balance BIGINT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (faction_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_health_faction_balance (faction_key, balance) VALUES ('ambulance', 0)
ON DUPLICATE KEY UPDATE faction_key=VALUES(faction_key);
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('health_require_medic_player','1','bool','Gesundheit nur durch Rettungsdienst-Spieler, keine Auto-Behandlung'),
('health_medic_share_percent','30','number','Anteil behandelnder Rettungsdienst-Spieler in Prozent, Rest Fraktion'),
('health_treatment_fee','50','number','Allgemeine Behandlung Gebuehr nur Spielgeld'),
('health_treat_distance','10','number','Naehe Patient zu Rettungsdienst bei Behandlung in Metern'),
('health_request_expire_hours','24','number','Gesundheit-Anfrage Warteschlange Ablauf in Stunden')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('rettungsqueue','Rettungsdienst Queue','fa-solid fa-truck-medical','/rettungsqueue',30)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v24_gesundheit_1','haupt','Gesundheit anfragen','Rettungsdienst-Spieler behandelt','G','gesundheit',711),
('v24_gesundheit_2','stadt','Arzttermin anfragen','Warteschlange Rettungsdienst','A','arzttermin',711),
('v24_gesundheit_3','fraktion','Rettungsdienst Queue','Patienten annehmen/behandeln','R','rettungsqueue',711),
('v24_gesundheit_4','fraktion','Rettungsdienst Bilanz','Fraktionskonto Spielgeld','R','rettungsbilanz',712),
('v24_gesundheit_5','handy','Meine Gesundheits-Anfragen','Status und Warteschlange','G','meinetermine',711)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_migrations (`version`) VALUES ('30_v24_gesundheit_rettungsdienst')
ON DUPLICATE KEY UPDATE version=VALUES(version);



-- ============================================================
-- v24 Audit-Fixes + Inventar mit Gewicht (Migration
-- 31_v24_audit_inventar): Staplerschein/Tasche als echte Items,
-- Kurs-Item, Job-Name feuerwehr, Menue-Kategorie job, eigenes
-- Inventar F2, Hotbar, Lager, Gewichtsbeschraenkung SQL.
-- ============================================================
ALTER TABLE rp_education_courses
    ADD COLUMN IF NOT EXISTS item_key VARCHAR(48) NOT NULL DEFAULT '';
UPDATE rp_education_courses SET item_key = 'staplerschein' WHERE course_key = 'stapler';
UPDATE rp_menu_items SET category = 'job' WHERE category = 'jobs';
CREATE TABLE IF NOT EXISTS rp_inventory_hotbar (
    citizenid VARCHAR(64) NOT NULL, slot INT NOT NULL,
    item_key VARCHAR(48) NOT NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (citizenid, slot)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_inventory_log (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    action VARCHAR(32) NOT NULL, item_key VARCHAR(48) NOT NULL DEFAULT '',
    amount INT NOT NULL DEFAULT 0, target_citizenid VARCHAR(64) NOT NULL DEFAULT '',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_inventory_log_player (citizenid, action, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('inventory_max_weight_g','30000','number','Inventar Max-Gewicht Gramm ohne Rucksack/Tasche'),
('inventory_rucksack_bonus_g','15000','number','Rucksack Item Bonus Max-Gewicht Gramm'),
('inventory_tasche_bonus_g','8000','number','Tasche Item Bonus Max-Gewicht Gramm'),
('inventory_warn_percent','90','number','Inventar Warnung ab Prozent voll'),
('inventory_hotbar_slots','5','number','Hotbar Slots'),
('inventory_show_distance','5','number','Item zeigen/geben Naehe in Metern'),
('inventory_stash_slots','50','number','Persoenliches Lager Slots'),
('inventory_stash_max_weight_g','200000','number','Persoenliches Lager Max-Gewicht Gramm'),
('inventory_vehicle_slots','30','number','Fahrzeuglager Slots'),
('inventory_vehicle_max_weight_g','100000','number','Fahrzeuglager Max-Gewicht Gramm')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('staplerschein','Staplerschein','Bestandener Stapler-Kurs, /zertifikate.','dokumente',20,0,0,'staplerschein.svg',0,1),
('tasche','Tasche','Erhoeht dein Inventar-Limit um 8 kg.','alltag',600,80,20,'tasche.svg',0,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('inventar','Inventar','fa-solid fa-box-open','/inventar',31),
('hotbar','Hotbar','fa-solid fa-layer-group','/hotbar',32)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v24_inventar_1','inventar','Inventar F2','Gewicht aktuell/max, Items','I','inventar',901),
('v24_inventar_2','inventar','Hotbar','Slots 1-5','H','hotbar',902),
('v24_inventar_3','inventar','Mein Lager','Getrennt vom Inventar','L','meinlager',903),
('v24_inventar_4','inventar','Fahrzeuglager','Kofferraum eigenes Fahrzeug','F','fahrzeuglager',904),
('v24_inventar_5','haupt','Inventar','F2 Gewicht und Hotbar','I','inventar',901)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_migrations (`version`) VALUES ('31_v24_audit_inventar')
ON DUPLICATE KEY UPDATE version=VALUES(version);



-- ============================================================
-- v25 Energie Plus (Migration 32_v25_energie_plus)
-- Stadtwerke-Job (Jobcenter), Strom/Wasser/Gas-Vertraege,
-- Zaehlerstand, Abschlag, Solar, Stoerungen per Spieler-Job.
-- Alles SQL, nur Spielgeld, 100% Selfmade.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_energy_places (
    place_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    city_key VARCHAR(48) NOT NULL DEFAULT 'eisenach',
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    radius DOUBLE NOT NULL DEFAULT 25, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (place_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_energy_tariffs (
    tariff_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    unit_label VARCHAR(24) NOT NULL DEFAULT 'kWh',
    connection_fee INT NOT NULL DEFAULT 0, monthly_fee INT NOT NULL DEFAULT 0,
    sort_order INT NOT NULL DEFAULT 0, active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (tariff_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_energy_contracts (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    tariff_key VARCHAR(48) NOT NULL, status VARCHAR(24) NOT NULL DEFAULT 'aktiv',
    meter_reading BIGINT NOT NULL DEFAULT 0,
    place_label VARCHAR(160) NOT NULL DEFAULT '',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_energy_contract_player (citizenid, tariff_key, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_energy_tickets (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    description VARCHAR(255) NOT NULL DEFAULT '',
    status VARCHAR(24) NOT NULL DEFAULT 'offen',
    worker_citizenid VARCHAR(64) NULL, dispatch_call_id BIGINT UNSIGNED NULL,
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    accepted_at TIMESTAMP NULL, completed_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_energy_ticket_status (status, created_at),
    KEY idx_energy_ticket_player (citizenid, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_energy_log (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    action VARCHAR(32) NOT NULL, detail VARCHAR(160) NOT NULL DEFAULT '',
    amount INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_energy_log_player (citizenid, action, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_energy_balance (
    faction_key VARCHAR(48) NOT NULL, balance BIGINT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (faction_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_energy_balance (faction_key, balance) VALUES ('stadtwerke', 0)
ON DUPLICATE KEY UPDATE faction_key=VALUES(faction_key);
INSERT INTO rp_energy_places (place_key,label,city_key,x,y,z,radius,sort_order) VALUES
('stadtwerke_eisenach','Stadtwerke Eisenach','eisenach',-552,-190,38.2,30,1),
('stadtwerke_gotha','Stadtwerke Gotha','gotha',1935,3775,32.5,30,2)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_energy_tariffs (tariff_key,label,unit_label,connection_fee,monthly_fee,sort_order,active) VALUES
('strom','Strom Eisenach','kWh',150,85,1,1),
('wasser','Wasser Eisenach','m3',90,45,2,1),
('gas','Gas Eisenach','kWh',120,70,3,1),
('solar','Solar Einspeisung','kWh',2500,0,4,0)
ON DUPLICATE KEY UPDATE label=VALUES(label),unit_label=VALUES(unit_label),connection_fee=VALUES(connection_fee),monthly_fee=VALUES(monthly_fee),sort_order=VALUES(sort_order),active=VALUES(active);
INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES
('stadtwerke','Stadtwerke Eisenach','civil',0,-552.0,-190.0,38.2)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=190,
    `description`='Strom, Wasser und Gas: Vertraege, Zaehler, Stoerungen vor Ort beheben. Direkt im Jobcenter annehmbar.'
    WHERE `name`='stadtwerke';
INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES
('stadtwerke',0,'Stadtwerke-Helfer',16.00,0),
('stadtwerke',1,'Netztechniker',21.00,0),
('stadtwerke',2,'Meister Versorgung',27.00,0),
('stadtwerke',3,'Stadtwerke-Leiter',34.00,1)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('energie_place_distance','25','number','Naehe zu Stadtwerken in Metern'),
('energie_max_contracts','4','number','Maximale aktive Energie-Vertraege je Spieler'),
('energie_meter_cooldown_days','1','number','Pause Zaehlerstand melden in Tagen'),
('energie_usage_min','40','number','Verbrauch je Zaehlerstand Minimum'),
('energie_usage_max','220','number','Verbrauch je Zaehlerstand Maximum'),
('energie_installment_cooldown_days','7','number','Pause Abschlag zahlen in Tagen'),
('energie_solar_install_fee','2500','number','Solaranlage Installation nur Spielgeld'),
('energie_solar_cooldown_days','1','number','Pause Solarertrag in Tagen'),
('energie_solar_payout_min','25','number','Solarertrag Minimum nur Spielgeld'),
('energie_solar_payout_max','90','number','Solarertrag Maximum nur Spielgeld'),
('energie_ticket_max_open','2','number','Maximale offene Stoerungen je Spieler'),
('energie_ticket_cooldown_days','0','number','Pause Stoerung melden in Tagen'),
('energie_repair_distance','25','number','Stoerung beheben nur vor Ort in Metern'),
('energie_repair_reward','120','number','Stoerung behoben Belohnung nur Spielgeld'),
('energie_worker_share_percent','40','number','Anteil Stadtwerke-Spieler Prozent, Rest Konto')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('energie_vertrag','Energie-Vertrag','Dein Stadtwerke-Vertrag, /meinevertraege.','energie',30,0,0,'energie_vertrag.svg',1,1),
('zaehlerkarte','Zaehlerkarte','Zaehlerstand melden, /zaehlerstand.','energie',20,0,0,'zaehlerkarte.svg',0,1),
('solarmodul','Solarmodul','Solaranlage Eisenach RP, /solarertrag.','energie',4000,2500,500,'solarmodul.svg',0,1),
('stoerungszettel','Stoerungszettel','Gemeldete Energie-Stoerung, /energie.','energie',10,0,0,'stoerungszettel.svg',1,1),
('stadtwerke_ausweis','Stadtwerke-Ausweis','Dienstausweis Stadtwerke Eisenach.','energie',20,0,0,'stadtwerke_ausweis.svg',0,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('energie','Energie','fa-solid fa-bolt','/energie',33),
('energiequeue','Stadtwerke Queue','fa-solid fa-screwdriver-wrench','/energiequeue',34)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v25_haupt_1','haupt','Energie / Stadtwerke','Vertraege, Zaehler, Solar','E','energie',1001),
('v25_stadt_1','stadt','Stadtwerke','Eisenach und Gotha','E','energie',1001),
('v25_stadt_2','stadt','Stromvertrag','Tarife Strom Wasser Gas','S','stromvertrag',1002),
('v25_stadt_3','stadt','Stoerung melden','Stadtwerke-Spieler kommen','S','stoerungmelden',1003),
('v25_job_1','job','Stadtwerke Queue','Stoerungen annehmen/beheben','E','energiequeue',1001),
('v25_charakter_1','charakter','Meine Energie-Vertraege','Zaehler und Abschlag','E','meinevertraege',1001),
('v25_handy_1','handy','Energie','Vertrag und Stoerung','E','energie',1001),
('v25_handy_2','handy','Energiebilanz','Verbrauch und Zahlungen','E','energiebilanz',1002)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('core','energie_plus','resources/[core]/energie_plus',59)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('32_v25_energie_plus')
ON DUPLICATE KEY UPDATE version=VALUES(version);


-- ============================================================
-- v26 Bauhof Plus (Migration 33_v26_bauhof_plus)
-- Bauhof-Job (jobcenter), Strassenschaeden melden, Reparaturen
-- und Winterdienst per Spieler-Job. Alles SQL, nur Spielgeld,
-- 100% Selfmade.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_bauhof_places (
    place_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    city_key VARCHAR(48) NOT NULL DEFAULT 'eisenach',
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    radius DOUBLE NOT NULL DEFAULT 25, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (place_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_bauhof_report_types (
    type_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    reward INT NOT NULL DEFAULT 0, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (type_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_bauhof_reports (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    report_type VARCHAR(48) NOT NULL, description VARCHAR(255) NOT NULL DEFAULT '',
    status VARCHAR(24) NOT NULL DEFAULT 'offen', reward INT NOT NULL DEFAULT 0,
    worker_citizenid VARCHAR(64) NULL, dispatch_call_id BIGINT UNSIGNED NULL,
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    accepted_at TIMESTAMP NULL, completed_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_bauhof_report_status (status, created_at),
    KEY idx_bauhof_report_player (citizenid, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_bauhof_log (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    action VARCHAR(32) NOT NULL, detail VARCHAR(160) NOT NULL DEFAULT '',
    amount INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_bauhof_log_player (citizenid, action, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_bauhof_balance (
    faction_key VARCHAR(48) NOT NULL, balance BIGINT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (faction_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_bauhof_balance (faction_key, balance) VALUES ('bauhof', 0)
ON DUPLICATE KEY UPDATE faction_key=VALUES(faction_key);
INSERT INTO rp_bauhof_places (place_key,label,city_key,x,y,z,radius,sort_order) VALUES
('bauhof_eisenach','Bauhof Eisenach','eisenach',-430,-240,38.2,30,1),
('bauhof_gotha','Bauhof Gotha','gotha',1860,3710,32.5,30,2)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_bauhof_report_types (type_key,label,reward,sort_order,active) VALUES
('schlagloch','Schlagloch',120,1,1),
('laterne','Defekte Laterne',90,2,1),
('graffiti','Graffiti',70,3,1),
('spielplatz','Spielplatz-Schaden',100,4,1),
('schild','Verkehrsschild',80,5,1),
('winter','Winterdienst noetig',110,6,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),reward=VALUES(reward),sort_order=VALUES(sort_order),active=VALUES(active);
INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES
('bauhof','Bauhof Eisenach','civil',0,-430.0,-240.0,38.2)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);
UPDATE `rp_jobs` SET `join_type`='jobcenter', `whitelist`=0, `sort_order`=200,
    `description`='Strassen, Laternen und Spielplaetze reparieren, Winterdienst. Direkt im Jobcenter annehmbar.'
    WHERE `name`='bauhof';
INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES
('bauhof',0,'Bauhof-Helfer',15.00,0),
('bauhof',1,'Strassenwaerter',20.00,0),
('bauhof',2,'Vorarbeiter Bauhof',26.00,0),
('bauhof',3,'Bauhof-Leiter',33.00,1)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('bauhof_place_distance','25','number','Naehe zum Bauhof in Metern'),
('bauhof_report_max_open','3','number','Maximale offene Bauhof-Meldungen je Spieler'),
('bauhof_report_cooldown_minutes','10','number','Pause Strassenschaden melden in Minuten'),
('bauhof_material_cooldown_minutes','30','number','Pause Bauhof-Material abholen in Minuten'),
('bauhof_repair_distance','25','number','Reparatur nur vor Ort in Metern'),
('bauhof_worker_share_percent','50','number','Anteil Bauhof-Spieler Prozent, Rest Konto'),
('bauhof_winter_cooldown_minutes','30','number','Pause Winterdienst in Minuten'),
('bauhof_winter_reward','80','number','Winterdienst Belohnung nur Spielgeld')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('bauhof_ausweis','Bauhof-Ausweis','Dienstausweis Bauhof Eisenach.','bauhof',20,0,0,'bauhof_ausweis.svg',0,1),
('bauhof_meldezettel','Bauhof-Meldezettel','Gemeldeter Strassenschaden, /bauhof.','bauhof',10,0,0,'bauhof_meldezettel.svg',1,1),
('bauhof_material','Bauhof-Material','Material fuer Reparaturen, /bauhofqueue.','bauhof',3000,0,0,'bauhof_material.svg',1,1),
('streusalz','Streusalz','Fuer Winterdienst, /winterdienst.','bauhof',2000,0,0,'streusalz.svg',1,1),
('verkehrshuetchen','Verkehrshuetchen','Baustelle absichern Eisenach RP.','bauhof',1200,50,10,'verkehrshuetchen.svg',1,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('bauhof','Bauhof','fa-solid fa-road','/bauhof',35),
('bauhofqueue','Bauhof Queue','fa-solid fa-screwdriver-wrench','/bauhofqueue',36)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v26_haupt_1','haupt','Bauhof','Strassenschaden und Winterdienst','B','bauhof',1101),
('v26_stadt_1','stadt','Bauhof Eisenach/Gotha','Meldungen und Material','B','bauhof',1101),
('v26_stadt_2','stadt','Strassenschaden melden','Schlagloch Laterne Graffiti','S','strassenschaden',1102),
('v26_job_1','job','Bauhof Queue','Annehmen und reparieren','B','bauhofqueue',1101),
('v26_job_2','job','Winterdienst','Streuen und raeumen','W','winterdienst',1102),
('v26_charakter_1','charakter','Meine Bauhof-Meldungen','Offen und erledigt','B','meinebauhofmeldungen',1101),
('v26_handy_1','handy','Bauhof','Schaden melden','B','bauhof',1101),
('v26_handy_2','handy','Bauhof-Bilanz','Meldungen und Reparaturen','B','bauhofbilanz',1102)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('jobs','bauhof_plus','resources/[jobs]/bauhof_plus',60)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('33_v26_bauhof_plus')
ON DUPLICATE KEY UPDATE version=VALUES(version);


-- ============================================================
-- v27 Pflege Plus (Migration 34_v27_pflege_plus)
-- Seniorenheim/ambulanter Pflegedienst als Spieler-Fraktion
-- (nur /fraktion), Anfragen und Betreuung per Spieler-Job.
-- Alles SQL, nur Spielgeld, 100% Selfmade.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_pflege_places (
    place_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    city_key VARCHAR(48) NOT NULL DEFAULT 'eisenach',
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    radius DOUBLE NOT NULL DEFAULT 25, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (place_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_pflege_service_types (
    type_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    fee INT NOT NULL DEFAULT 0, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (type_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_pflege_requests (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    service_type VARCHAR(48) NOT NULL, description VARCHAR(255) NOT NULL DEFAULT '',
    status VARCHAR(24) NOT NULL DEFAULT 'offen', fee INT NOT NULL DEFAULT 0,
    worker_citizenid VARCHAR(64) NULL, dispatch_call_id BIGINT UNSIGNED NULL,
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    accepted_at TIMESTAMP NULL, completed_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_pflege_request_status (status, created_at),
    KEY idx_pflege_request_player (citizenid, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_pflege_log (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    action VARCHAR(32) NOT NULL, detail VARCHAR(160) NOT NULL DEFAULT '',
    amount INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_pflege_log_player (citizenid, action, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_pflege_balance (
    faction_key VARCHAR(48) NOT NULL, balance BIGINT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (faction_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_pflege_balance (faction_key, balance) VALUES ('pflege', 0)
ON DUPLICATE KEY UPDATE faction_key=VALUES(faction_key);
INSERT INTO rp_pflege_places (place_key,label,city_key,x,y,z,radius,sort_order) VALUES
('seniorenheim_eisenach','Seniorenheim Eisenach','eisenach',-720,-820,29,30,1),
('seniorenheim_gotha','Seniorenheim Gotha','gotha',1750,3600,32.5,30,2)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_pflege_service_types (type_key,label,fee,sort_order,active) VALUES
('betreuung','Betreuung zu Hause',60,1,1),
('einkaufshilfe','Einkaufshilfe',45,2,1),
('begleitung','Begleitung zum Arzt/Termin',55,3,1),
('hausbesuch','Hausbesuch und Kontrolle',50,4,1),
('essen','Essen bringen',40,5,1),
('mobilitaet','Mobilitaet und Spaziergang',45,6,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),fee=VALUES(fee),sort_order=VALUES(sort_order),active=VALUES(active);
INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES
('pflege','Pflege Eisenach','civil',1,-720.0,-820.0,29.0)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);
UPDATE `rp_jobs` SET `join_type`='fraktion', `whitelist`=1, `sort_order`=70,
    `description`='Seniorenheim und ambulanter Pflegedienst. Nur per /fraktion mit Bewerbung/Einladung, kein Jobcenter.'
    WHERE `name`='pflege';
INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES
('pflege',0,'Pflege-Helfer',15.00,0),
('pflege',1,'Pflegefachkraft',21.00,0),
('pflege',2,'Stationsleitung Pflege',27.00,0),
('pflege',3,'Pflegedienst-Leitung',34.00,1)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('pflege_place_distance','25','number','Naehe zum Seniorenheim in Metern'),
('pflege_request_max_open','3','number','Maximale offene Pflegeanfragen je Spieler'),
('pflege_request_cooldown_minutes','10','number','Pause Pflegeanfrage in Minuten'),
('pflege_material_cooldown_minutes','30','number','Pause Pflegematerial abholen in Minuten'),
('pflege_care_distance','25','number','Betreuung nur vor Ort in Metern'),
('pflege_worker_share_percent','50','number','Anteil Pflege-Spieler Prozent, Rest Konto')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('pflege_ausweis','Pflege-Ausweis','Dienstausweis Pflege Eisenach.','pflege',20,0,0,'pflege_ausweis.svg',0,1),
('pflege_anfragezettel','Pflege-Anfragezettel','Gestellte Pflegeanfrage, /pflege.','pflege',10,0,0,'pflege_anfragezettel.svg',1,1),
('pflegeset','Pflegeset','Material fuer Betreuung, /pflegequeue.','pflege',1500,0,0,'pflegeset.svg',1,1),
('pflege_nachweis','Pflege-Nachweis','Erledigte Betreuung Eisenach RP.','pflege',10,0,0,'pflege_nachweis.svg',1,1),
('seniorenkarte','Seniorenkarte','Karte Seniorenheim Eisenach/Gotha.','pflege',20,0,0,'seniorenkarte.svg',0,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('pflege','Pflege','fa-solid fa-hand-holding-heart','/pflege',37),
('pflegequeue','Pflege Queue','fa-solid fa-heart-pulse','/pflegequeue',38)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v27_haupt_1','haupt','Pflege','Seniorenheim und Hausbesuche','P','pflege',1201),
('v27_stadt_1','stadt','Seniorenheim Eisenach/Gotha','Anfrage und Material','S','pflege',1201),
('v27_stadt_2','stadt','Pflegeanfrage stellen','Betreuung Einkauf Begleitung','P','pflegeanfrage',1202),
('v27_fraktion_1','fraktion','Pflege Queue','Annehmen und betreuen','P','pflegequeue',1201),
('v27_job_1','job','Pflege Queue','Nur Pflege im Dienst','P','pflegequeue',1201),
('v27_charakter_1','charakter','Meine Pflegeanfragen','Offen und erledigt','P','meinepflege',1201),
('v27_handy_1','handy','Pflege','Anfrage stellen','P','pflege',1201),
('v27_handy_2','handy','Pflege-Bilanz','Anfragen und Betreuungen','P','pflegebilanz',1202)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('fraktionen','pflege_plus','resources/[fraktionen]/pflege_plus',61)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('34_v27_pflege_plus')
ON DUPLICATE KEY UPDATE version=VALUES(version);


-- ============================================================
-- v28 Ordnungsamt Plus (Migration 35_v28_ordnungsamt_plus)
-- Ordnungsamt als Spieler-Fraktion (nur /fraktion), Verstoesse
-- melden und vor Ort per Spieler-Job pruefen. Alles SQL, nur
-- Spielgeld, 100% Selfmade.
-- ============================================================
CREATE TABLE IF NOT EXISTS rp_ordnung_places (
    place_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    city_key VARCHAR(48) NOT NULL DEFAULT 'eisenach',
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    radius DOUBLE NOT NULL DEFAULT 25, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (place_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_ordnung_report_types (
    type_key VARCHAR(48) NOT NULL, label VARCHAR(120) NOT NULL,
    fine INT NOT NULL DEFAULT 0, sort_order INT NOT NULL DEFAULT 0,
    active TINYINT(1) NOT NULL DEFAULT 1,
    PRIMARY KEY (type_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_ordnung_requests (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    report_type VARCHAR(48) NOT NULL, description VARCHAR(255) NOT NULL DEFAULT '',
    status VARCHAR(24) NOT NULL DEFAULT 'offen', fine INT NOT NULL DEFAULT 0,
    worker_citizenid VARCHAR(64) NULL, dispatch_call_id BIGINT UNSIGNED NULL,
    x DOUBLE NOT NULL DEFAULT 0, y DOUBLE NOT NULL DEFAULT 0, z DOUBLE NOT NULL DEFAULT 0,
    accepted_at TIMESTAMP NULL, completed_at TIMESTAMP NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_ordnung_request_status (status, created_at),
    KEY idx_ordnung_request_player (citizenid, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_ordnung_log (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT, citizenid VARCHAR(64) NOT NULL,
    action VARCHAR(32) NOT NULL, detail VARCHAR(160) NOT NULL DEFAULT '',
    amount INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (id), KEY idx_ordnung_log_player (citizenid, action, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS rp_ordnung_balance (
    faction_key VARCHAR(48) NOT NULL, balance BIGINT NOT NULL DEFAULT 0,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (faction_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
INSERT INTO rp_ordnung_balance (faction_key, balance) VALUES ('ordnungsamt', 0)
ON DUPLICATE KEY UPDATE faction_key=VALUES(faction_key);
INSERT INTO rp_ordnung_places (place_key,label,city_key,x,y,z,radius,sort_order) VALUES
('ordnungsamt_eisenach','Ordnungsamt Eisenach','eisenach',-540,-210,37.6,30,1),
('ordnungsamt_gotha','Ordnungsamt Gotha','gotha',1830,3680,32.5,30,2)
ON DUPLICATE KEY UPDATE label=VALUES(label),city_key=VALUES(city_key),x=VALUES(x),y=VALUES(y),z=VALUES(z),radius=VALUES(radius),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_ordnung_report_types (type_key,label,fine,sort_order,active) VALUES
('falschparken','Falschparken',35,1,1),
('laerm','Laermbelaestigung',50,2,1),
('muell','Muell / illegale Ablagerung',40,3,1),
('markt','Markt / Gewerbe ohne Erlaubnis',60,4,1),
('hund','Hund ohne Leine / Kot',30,5,1),
('baustelle','Baustelle nicht gesichert',75,6,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),fine=VALUES(fine),sort_order=VALUES(sort_order),active=VALUES(active);
INSERT INTO `rp_jobs` (`name`,`label`,`type`,`whitelist`,`duty_x`,`duty_y`,`duty_z`) VALUES
('ordnungsamt','Ordnungsamt Eisenach','civil',1,-540.0,-210.0,37.6)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`duty_x`=VALUES(`duty_x`),`duty_y`=VALUES(`duty_y`),`duty_z`=VALUES(`duty_z`);
UPDATE `rp_jobs` SET `join_type`='fraktion', `whitelist`=1, `sort_order`=71,
    `description`='Ordnungsamt Eisenach/Gotha: Verstoesse pruefen, Knoellchen, Markt- und Laermkontrolle. Nur per /fraktion, kein Jobcenter.'
    WHERE `name`='ordnungsamt';
INSERT INTO `rp_job_grades` (`job`,`grade`,`label`,`salary_hour`,`is_boss`) VALUES
('ordnungsamt',0,'Ordnungsamt-Anwaerter',15.00,0),
('ordnungsamt',1,'Ordnungsamt-Mitarbeiter',21.00,0),
('ordnungsamt',2,'Ordnungsamt-Teamleiter',27.00,0),
('ordnungsamt',3,'Ordnungsamt-Leitung',34.00,1)
ON DUPLICATE KEY UPDATE `label`=VALUES(`label`),`salary_hour`=VALUES(`salary_hour`),`is_boss`=VALUES(`is_boss`);
INSERT INTO rp_settings (`setting_key`,`value`,`value_type`,`description`) VALUES
('ordnung_place_distance','25','number','Naehe zum Ordnungsamt in Metern'),
('ordnung_report_max_open','3','number','Maximale offene Ordnungsmeldungen je Spieler'),
('ordnung_report_cooldown_minutes','10','number','Pause Ordnungsmeldung in Minuten'),
('ordnung_material_cooldown_minutes','30','number','Pause Ordnungsmaterial abholen in Minuten'),
('ordnung_check_distance','25','number','Pruefung nur vor Ort in Metern'),
('ordnung_worker_share_percent','50','number','Anteil Ordnungsamt-Spieler Prozent, Rest Konto')
ON DUPLICATE KEY UPDATE value=VALUES(value),value_type=VALUES(value_type),description=VALUES(description);
INSERT INTO rp_items (item_key,label,description,category,weight,price,sell_price,image,stackable,active) VALUES
('ordnungsamt_ausweis','Ordnungsamt-Ausweis','Dienstausweis Ordnungsamt Eisenach.','ordnung',20,0,0,'ordnungsamt_ausweis.svg',0,1),
('ordnung_meldezettel','Ordnungs-Meldezettel','Gemeldeter Verstoss, /ordnung.','ordnung',10,0,0,'ordnung_meldezettel.svg',1,1),
('knoellchenblock','Knoellchenblock','Verwarnungen ausstellen, /ordnungqueue.','ordnung',300,0,0,'knoellchenblock.svg',1,1),
('ordnung_nachweis','Ordnungs-Nachweis','Gepruefter Verstoss Eisenach RP.','ordnung',10,0,0,'ordnung_nachweis.svg',1,1),
('laermmessgeraet','Laermmessgeraet','Laerm messen Eisenach RP.','ordnung',600,150,30,'laermmessgeraet.svg',0,1)
ON DUPLICATE KEY UPDATE label=VALUES(label),description=VALUES(description),category=VALUES(category),weight=VALUES(weight),price=VALUES(price),sell_price=VALUES(sell_price),image=VALUES(image),stackable=VALUES(stackable),active=1;
INSERT INTO rp_phone_apps (app_key,label,icon,command_hint,sort_order) VALUES
('ordnung','Ordnungsamt','fa-solid fa-scale-balanced','/ordnung',39),
('ordnungqueue','Ordnungs Queue','fa-solid fa-triangle-exclamation','/ordnungqueue',40)
ON DUPLICATE KEY UPDATE label=VALUES(label),icon=VALUES(icon),command_hint=VALUES(command_hint),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_menu_items (menu_key, category, title, subtitle, icon, command, sort_order) VALUES
('v28_haupt_1','haupt','Ordnungsamt','Verstoss melden und pruefen','O','ordnung',1301),
('v28_stadt_1','stadt','Ordnungsamt Eisenach/Gotha','Meldung und Material','O','ordnung',1301),
('v28_stadt_2','stadt','Verstoss melden','Falschparken Laerm Muell','V','ordnungmeldung',1302),
('v28_fraktion_1','fraktion','Ordnungs Queue','Annehmen und pruefen','O','ordnungqueue',1301),
('v28_job_1','job','Ordnungs Queue','Nur Ordnungsamt im Dienst','O','ordnungqueue',1301),
('v28_charakter_1','charakter','Meine Ordnungsmeldungen','Offen und erledigt','O','meineordnung',1301),
('v28_handy_1','handy','Ordnungsamt','Verstoss melden','O','ordnung',1301),
('v28_handy_2','handy','Ordnungs-Bilanz','Meldungen und Pruefungen','O','ordnungbilanz',1302)
ON DUPLICATE KEY UPDATE category=VALUES(category),title=VALUES(title),subtitle=VALUES(subtitle),icon=VALUES(icon),command=VALUES(command),sort_order=VALUES(sort_order),active=1;
INSERT INTO rp_resource_registry (category, name, path, start_order) VALUES
('fraktionen','ordnungsamt_plus','resources/[fraktionen]/ordnungsamt_plus',62)
ON DUPLICATE KEY UPDATE category=VALUES(category),path=VALUES(path),start_order=VALUES(start_order);
INSERT INTO rp_migrations (`version`) VALUES ('35_v28_ordnungsamt_plus')
ON DUPLICATE KEY UPDATE version=VALUES(version);


SET UNIQUE_CHECKS = 1;
SET FOREIGN_KEY_CHECKS = 1;
-- Fertig: Eisenach RP Datenbank komplett importiert.
