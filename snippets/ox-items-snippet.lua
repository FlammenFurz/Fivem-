-- ============================================================
-- Eisenach RP - Item-Definitionen für ox_inventory
-- Diese Einträge in ox_inventory/data/items.lua einfügen
-- (in die große Tabelle, Kommas beachten), danach Server
-- neu starten. Ohne diese Items schlagen Shop-Käufe fehl
-- und das Geld wird automatisch zurückerstattet.
-- ============================================================

['wasser'] = {
    label = 'Wasserflasche',
    weight = 500,
    stack = true,
    close = true,
    consume = 1,
    description = 'Eine Flasche Wasser (0,5 l).',
},
['broetchen'] = {
    label = 'Belegtes Brötchen',
    weight = 300,
    stack = true,
    close = true,
    consume = 1,
    description = 'Frisch belegt aus Eisenach.',
},
['kaffee'] = {
    label = 'Kaffee to go',
    weight = 300,
    stack = true,
    close = true,
    consume = 1,
    description = 'Heißer Kaffee zum Mitnehmen.',
},
['energydrink'] = {
    label = 'Energydrink',
    weight = 350,
    stack = true,
    close = true,
    consume = 1,
    description = 'Gibt dir einen Schub.',
},
['schokoriegel'] = {
    label = 'Schokoriegel',
    weight = 100,
    stack = true,
    close = true,
    consume = 1,
    description = 'Süßer Snack für unterwegs.',
},
['verbandskasten'] = {
    label = 'Verbandskasten',
    weight = 1500,
    stack = false,
    close = true,
    description = 'Erste Hilfe für unterwegs.',
},
['reparaturset'] = {
    label = 'Reparaturset',
    weight = 3000,
    stack = false,
    close = true,
    description = 'Werkzeug für kleine Fahrzeugreparaturen.',
},
['benzin_kanister'] = {
    label = 'Benzinkanister',
    weight = 8000,
    stack = false,
    close = true,
    description = '10 Liter Kraftstoff.',
},

-- Version 5: Angeln und Wartburg-Führung
['fisch'] = {
    label = 'Fisch',
    weight = 800,
    stack = true,
    close = true,
    description = 'Frisch gefangen an der Hörsel.',
},
['andenken_wartburg'] = {
    label = 'Wartburg-Andenken',
    weight = 200,
    stack = true,
    close = true,
    description = 'Erinnerung an die Wartburg-Führung in Eisenach.',
},

-- Version 6: Weihnachtsmarkt Eisenach
['gluehwein'] = {
    label = 'Glühwein',
    weight = 400,
    stack = true,
    close = true,
    consume = 1,
    description = 'Heißer Glühwein vom Weihnachtsmarkt Eisenach.',
},
['kinderpunsch'] = {
    label = 'Kinderpunsch',
    weight = 400,
    stack = true,
    close = true,
    consume = 1,
    description = 'Heißer Kinderpunsch, ohne Alkohol.',
},
['bratwurst_weihnacht'] = {
    label = 'Thüringer Bratwurst',
    weight = 300,
    stack = true,
    close = true,
    consume = 1,
    description = 'Frisch vom Grill am Weihnachtsmarkt.',
},
['lebkuchen'] = {
    label = 'Lebkuchenherz',
    weight = 200,
    stack = true,
    close = true,
    consume = 1,
    description = 'Lebkuchenherz mit Zuckerschrift.',
},

-- Zusatz-Items SQL-Neuaufbau (Shops/Crafting)
['brot'] = { label = 'Brot', weight = 400, stack = true, close = true, consume = 1 },
['apfel'] = { label = 'Apfel', weight = 150, stack = true, close = true, consume = 1 },
['fertiggericht'] = { label = 'Fertiggericht', weight = 500, stack = true, close = true, consume = 1 },
['bratwurst'] = { label = 'Bratwurst', weight = 300, stack = true, close = true, consume = 1 },
['gebrannte_mandeln'] = { label = 'Gebrannte Mandeln', weight = 200, stack = true, close = true, consume = 1 },
['holz'] = { label = 'Holz', weight = 1000, stack = true },
['metall'] = { label = 'Metall', weight = 1000, stack = true },
['werkzeug'] = { label = 'Werkzeug', weight = 800, stack = true },
['verband'] = { label = 'Verband', weight = 100, stack = true },
['alkohol'] = { label = 'Desinfektionsmittel', weight = 300, stack = true },
['wurst'] = { label = 'Wurst (roh)', weight = 300, stack = true },
['reparaturkit'] = { label = 'Reparatur-Kit', weight = 1500, stack = true },
['moebel_stuhl'] = { label = 'Holzstuhl', weight = 3000, stack = true },
['moebel_tisch'] = { label = 'Holztisch', weight = 5000, stack = true },
['bratwurst_teller'] = { label = 'Bratwurst-Teller', weight = 600, stack = true, close = true, consume = 1 },
