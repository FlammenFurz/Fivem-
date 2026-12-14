# Alte Struktur deaktiviert (v10)

Seit v10 liegt jede Resource in ihrem eigenen Ordner:
`resources/[core]/`, `[fraktionen]/` (feuerwehr, polizei, rettungsdienst, gericht, presse, makler),
`[jobs]/` (opel, werkstatt, taxi, bus, muell, paket, lieferung, shop, jobcenter),
`[spieler]/` (handy, hud, inventar, charakter), `[wirtschaft]/` (bank, firmen, markt),
`[immobilien]/haeuser`, `[crime]/` (aktivitaeten, gangs), `[fahrzeuge]/fahrzeuge`.

Die alten `eisenach_*`-Ordner hier sind deaktiviert (leeres fxmanifest, keine Scripts, kein ensure in custom.cfg).
Sie koennen geloescht werden. Start-Reihenfolge: `config/custom.cfg`, Registry: SQL `rp_resource_registry`.
