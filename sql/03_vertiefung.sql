-- Eisenach RP SQL v2 - Vertiefung: Haeuser, Lieferketten, Admin-Rollen,
-- Tagesaufgaben, Sicherheit und Indizes.
-- Neuinstallation: nach 01_grund.sql und 02_seed.sql importieren.
-- Update von v1: nur diese Datei importieren. Sie ist fuer Wiederholungen
-- ausgelegt (IF NOT EXISTS / ON DUPLICATE KEY UPDATE).
SET NAMES utf8mb4;
SET time_zone = '+01:00';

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
