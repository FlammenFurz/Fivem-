-- Eisenach RP v7: Aktivitaeten, Crime und NPC-Zeugen (alles per Datenbank)
-- 100% Selfmade. Orte, Beute, Cooldowns, Mindest-Polizei, Belohnungen,
-- Strafen, Zeugen-Chancen und Verzoegerungen stehen in SQL.
-- Neuinstallation: nach 01-09 importieren. Update von v6: nur diese Datei.
-- Wiederholbar (IF NOT EXISTS / ON DUPLICATE KEY UPDATE).
SET NAMES utf8mb4;
SET time_zone = '+01:00';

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

INSERT INTO `rp_announcements` (`body`,`sort_order`) VALUES
('Neu: /aktivitaeten - Bankraub, Juwelenraub, Angeln, Farming, Casino light und vieles mehr.',10),
('NPC-Zeugen rufen bei Straftaten die Polizei an. Maske hilft, ist aber kein Freifahrtschein.',11);

INSERT INTO `rp_migrations` (`version`) VALUES ('10_aktivitaeten_crime_zeugen')
ON DUPLICATE KEY UPDATE `version`=VALUES(`version`);
