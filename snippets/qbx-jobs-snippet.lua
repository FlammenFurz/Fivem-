-- ============================================================
-- Eisenach RP - eigene Job-Datenliste fuer qbx_core (100% selfmade)
-- Abgeleitet aus unseren SQL-Tabellen rp_jobs/rp_job_grades
-- (sql/02_seed.sql, Beitrittsweg in sql/07_fraktionen_jobcenter.sql).
-- Das ist KEIN fremdes Script, nur unsere eigenen Job-/Rangnamen in
-- dem Format, das qbx_core als Datenliste erwartet.
-- SO GEHT ES: Eintraege in resources/[qbx]/qbx_core/shared/jobs.lua
-- in die Jobs-Tabelle einfuegen. Gibt es 'police', 'ambulance' oder
-- 'mechanic' schon, diese Eintraege ERSETZEN statt doppelt einfuegen.
-- payment = 0, weil jobcenter das Gehalt selbst aus SQL zahlt.
-- Fraktionen (police/ambulance/feuerwehr/richter/makler/presse) sind
-- hier nur als Daten eingetragen; Beitritt nur per /fraktion.
-- ============================================================

    ['arbeitslos'] = {
        label = 'Arbeitslos',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Arbeitslos', payment = 0 },
        },
    },
    ['police'] = {
        label = 'Polizei Eisenach',
        type = 'leo',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Polizeianwärter', payment = 0 },
            ['1'] = { name = 'Polizeimeister', payment = 0 },
            ['2'] = { name = 'Polizeiobermeister', payment = 0 },
            ['3'] = { name = 'Polizeihauptmeister', payment = 0 },
            ['4'] = { name = 'Polizeidirektor', payment = 0, isboss = true },
        },
    },
    ['ambulance'] = {
        label = 'Rettungsdienst St. Georg Klinikum',
        type = 'ems',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Rettungssanitäter in Ausbildung', payment = 0 },
            ['1'] = { name = 'Rettungssanitäter', payment = 0 },
            ['2'] = { name = 'Notfallsanitäter', payment = 0 },
            ['3'] = { name = 'Leitender Notarzt', payment = 0, isboss = true },
        },
    },
    ['feuerwehr'] = {
        label = 'Feuerwehr Eisenach',
        type = 'ems',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Feuerwehranwärter', payment = 0 },
            ['1'] = { name = 'Feuerwehrmann', payment = 0 },
            ['2'] = { name = 'Oberbrandmeister', payment = 0 },
            ['3'] = { name = 'Stadtbrandinspektor', payment = 0, isboss = true },
        },
    },
    ['opel'] = {
        label = 'Opel-Werk Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Produktionshelfer', payment = 0 },
            ['1'] = { name = 'Facharbeiter', payment = 0 },
            ['2'] = { name = 'Schichtleiter', payment = 0 },
            ['3'] = { name = 'Werksleiter', payment = 0, isboss = true },
        },
    },
    ['taxi'] = {
        label = 'Taxi Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Taxifahrer', payment = 0 },
            ['1'] = { name = 'Fahrer mit Ortskunde', payment = 0 },
            ['2'] = { name = 'Fuhrparkleiter', payment = 0, isboss = true },
        },
    },
    ['bus'] = {
        label = 'Stadtverkehr Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Busfahrer', payment = 0 },
            ['1'] = { name = 'Linienfahrer', payment = 0 },
            ['2'] = { name = 'Betriebsleiter', payment = 0, isboss = true },
        },
    },
    ['muell'] = {
        label = 'Müllabfuhr Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Müllwerker', payment = 0 },
            ['1'] = { name = 'Fahrer', payment = 0 },
            ['2'] = { name = 'Kolonnenführer', payment = 0, isboss = true },
        },
    },
    ['paket'] = {
        label = 'Paketdienst Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Paketbote', payment = 0 },
            ['1'] = { name = 'Zusteller', payment = 0 },
            ['2'] = { name = 'Depotleiter', payment = 0, isboss = true },
        },
    },
    ['mechanic'] = {
        label = 'Werkstatt Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Azubi', payment = 0 },
            ['1'] = { name = 'Mechaniker', payment = 0 },
            ['2'] = { name = 'Meister', payment = 0 },
            ['3'] = { name = 'Werkstattleiter', payment = 0, isboss = true },
        },
    },
    ['lieferant'] = {
        label = 'Lieferfahrer Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Lieferfahrer', payment = 0 },
            ['1'] = { name = 'Fernfahrer', payment = 0 },
            ['2'] = { name = 'Disponent', payment = 0, isboss = true },
        },
    },
    ['shop'] = {
        label = 'Tankstelle & Shop Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Verkäufer', payment = 0 },
            ['1'] = { name = 'Schichtleiter', payment = 0 },
            ['2'] = { name = 'Filialleiter', payment = 0, isboss = true },
        },
    },
    ['richter'] = {
        label = 'Amtsgericht Eisenach',
        type = 'justiz',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Richter', payment = 0 },
            ['1'] = { name = 'Direktor des Amtsgerichts', payment = 0, isboss = true },
        },
    },
    ['presse'] = {
        label = 'Eisenach Presse',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Reporter', payment = 0 },
            ['1'] = { name = 'Chefredakteur', payment = 0, isboss = true },
        },
    },
    ['makler'] = {
        label = 'Immobilien Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Makler', payment = 0 },
            ['1'] = { name = 'Immobilienleiter', payment = 0, isboss = true },
        },
    },    ['mining'] = {
        label = 'Mining Eisenach (Spielgeld)',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Mining-Helfer', payment = 0 },
            ['1'] = { name = 'Anlagen-Techniker', payment = 0 },
            ['2'] = { name = 'Mining-Meister', payment = 0 },
            ['3'] = { name = 'Mining-Leiter', payment = 0, isboss = true },
        },
    },
    ['stadtwerke'] = {
        label = 'Stadtwerke Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Stadtwerke-Helfer', payment = 0 },
            ['1'] = { name = 'Netztechniker', payment = 0 },
            ['2'] = { name = 'Meister Versorgung', payment = 0 },
            ['3'] = { name = 'Stadtwerke-Leiter', payment = 0, isboss = true },
        },
    },
    ['bauhof'] = {
        label = 'Bauhof Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Bauhof-Helfer', payment = 0 },
            ['1'] = { name = 'Strassenwaerter', payment = 0 },
            ['2'] = { name = 'Vorarbeiter Bauhof', payment = 0 },
            ['3'] = { name = 'Bauhof-Leiter', payment = 0, isboss = true },
        },
    },
    ['pflege'] = {
        label = 'Pflege Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Pflege-Helfer', payment = 0 },
            ['1'] = { name = 'Pflegefachkraft', payment = 0 },
            ['2'] = { name = 'Stationsleitung Pflege', payment = 0 },
            ['3'] = { name = 'Pflegedienst-Leitung', payment = 0, isboss = true },
        },
    },
    ['ordnungsamt'] = {
        label = 'Ordnungsamt Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Ordnungsamt-Anwaerter', payment = 0 },
            ['1'] = { name = 'Ordnungsamt-Mitarbeiter', payment = 0 },
            ['2'] = { name = 'Ordnungsamt-Teamleiter', payment = 0 },
            ['3'] = { name = 'Ordnungsamt-Leitung', payment = 0, isboss = true },
        },
    },
}
