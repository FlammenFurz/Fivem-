-- Eisenach RP v6: Ingame-Bezahlen, EC-Karte, PayPal/Klarna-Konten, Schulden + Schufa
-- Alles Ingame/SQL, keine echten Konten oder Gelder. Namen nur als RP-Bezeichnung.
SET NAMES utf8mb4;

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
