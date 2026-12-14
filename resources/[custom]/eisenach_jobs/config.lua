
Config = {}
Config.SalaryTickMinutes = 15
Config.TaskCooldownSec = 120
-- Arbeitsorte/Arbeitsagentur (thematisch Eisenach)
Config.JobCenter = { x = -262.0, y = -964.0, z = 31.2 }
Config.CivilJobs = { 'opel', 'taxi', 'bus', 'muell', 'paket', 'mechanic', 'lieferant', 'shop' }
Config.Tasks = {
    opel = { label = 'Karosserie montieren', reward = 45, skill = 'handwerk' },
    taxi = { label = 'Fahrgast befoerdern', reward = 35, skill = 'fahren' },
    bus = { label = 'Linie fahren', reward = 40, skill = 'fahren' },
    muell = { label = 'Tonnen leeren', reward = 38, skill = 'sport' },
    paket = { label = 'Pakete zustellen', reward = 36, skill = 'fahren' },
    mechanic = { label = 'Fahrzeug reparieren', reward = 50, skill = 'handwerk' },
    lieferant = { label = 'Ware ausliefern', reward = 42, skill = 'fahren' },
    shop = { label = 'Kunden bedienen', reward = 30, skill = 'verkauf' },
    police = { label = 'Streife fahren', reward = 40, skill = 'fahren' },
    ambulance = { label = 'Patient versorgen', reward = 45, skill = 'medizin' },
    feuerwehr = { label = 'Einsatzbereitschaft', reward = 40, skill = 'sport' },
}
