-- ============================================================
-- Eisenach RP (SQL-Neuaufbau) - Stufe 1: Grund-Schema
-- MariaDB 10.9+ / MySQL 8, Import z. B. per HeidiSQL, phpMyAdmin
-- oder:  mysql -u BENUTZER -p DATENBANK < sql/01_grund.sql
-- Alle Spieldaten liegen in diesen Tabellen (kein JSON).
-- ============================================================
SET NAMES utf8mb4;
SET time_zone = '+01:00';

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
