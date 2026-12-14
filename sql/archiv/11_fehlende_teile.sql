-- Eisenach RP v8: NUR fehlende Teile (Daniel: "Nur fehlende einbauen")
-- ox_target, ox_inventory-Stashes, pma-voice/Funk, Appearance/Multicharacter,
-- Fahrzeug-Schluessel/Tuning, Rechnungen, Gangs, KI-NPCs. Alles SQL, 100% Selfmade.
-- Vorhandene Jobs/Haeuser/Banking/Handy/HUD/MDT werden NICHT ersetzt.
SET NAMES utf8mb4;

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
INSERT INTO rp_npc_dialogs (npc_key,keyword,answer,sort_order) VALUES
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
