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
