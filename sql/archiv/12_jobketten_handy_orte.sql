-- Eisenach RP v9: Job-Ketten fuer alle Jobs, Handy-Apps, neue Orte.
-- Alles SQL, 100% Selfmade. Opel-Kette (sql/05) bleibt unveraendert.
SET NAMES utf8mb4;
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
