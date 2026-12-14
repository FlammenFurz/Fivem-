-- ============================================================
-- Eisenach RP - Job-Definitionen fuer qbx_core
-- SO GEHT ES: Diese Eintraege in die Datei
--   resources/[qbx]/qbx_core/shared/jobs.lua
-- in die Jobs-Tabelle einfuegen (vor der schliessenden Klammer).
-- Gibt es 'police', 'ambulance' oder 'mechanic' schon, diese
-- Eintraege ERSETZEN statt doppelt einzufuegen.
-- payment = 0, weil das Gehalt daniel_rp_jobs selbst zahlt
-- (sonst wuerde QBox zusaetzlich zahlen).
-- Danach Server neu starten. Die Konsole von daniel_rp_jobs
-- meldet, ob alle Jobs gefunden wurden.
-- ============================================================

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
            ['0'] = { name = 'Rettungssanitaeter in Ausbildung', payment = 0 },
            ['1'] = { name = 'Rettungssanitaeter', payment = 0 },
            ['2'] = { name = 'Notfallsanitaeter', payment = 0 },
            ['3'] = { name = 'Leitender Notarzt', payment = 0, isboss = true },
        },
    },
    ['feuerwehr'] = {
        label = 'Feuerwehr Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Feuerwehranwaerter', payment = 0 },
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
            ['0'] = { name = 'Montagehelfer', payment = 0 },
            ['1'] = { name = 'Facharbeiter Montage', payment = 0 },
            ['2'] = { name = 'Vorarbeiter', payment = 0 },
            ['3'] = { name = 'Schichtleiter', payment = 0, isboss = true },
        },
    },
    ['taxi'] = {
        label = 'Taxi Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Taxifahrer', payment = 0 },
            ['1'] = { name = 'Erfahrener Taxifahrer', payment = 0 },
            ['2'] = { name = 'Fuhrparkleiter', payment = 0, isboss = true },
        },
    },
    ['busfahrer'] = {
        label = 'Stadtverkehr Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Busfahrer', payment = 0 },
            ['1'] = { name = 'Linienfahrer', payment = 0 },
            ['2'] = { name = 'Betriebsleiter', payment = 0, isboss = true },
        },
    },
    ['muellabfuhr'] = {
        label = 'Muellabfuhr Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Muellwerker', payment = 0 },
            ['1'] = { name = 'Fahrer Muellabfuhr', payment = 0 },
            ['2'] = { name = 'Tourenleiter', payment = 0, isboss = true },
        },
    },
    ['paketbote'] = {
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
        type = 'mechanic',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Werkstatthelfer', payment = 0 },
            ['1'] = { name = 'Kfz-Mechatroniker', payment = 0 },
            ['2'] = { name = 'Werkstattmeister', payment = 0, isboss = true },
        },
    },
    ['lieferfahrer'] = {
        label = 'Lieferfahrer Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Lieferfahrer', payment = 0 },
            ['1'] = { name = 'Berufskraftfahrer', payment = 0 },
            ['2'] = { name = 'Disponent', payment = 0, isboss = true },
        },
    },
    ['shopverkaeufer'] = {
        label = 'Tankstelle & Shop Eisenach',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Verkaeufer', payment = 0 },
            ['1'] = { name = 'Schichtfuehrer Shop', payment = 0 },
            ['2'] = { name = 'Filialleiter', payment = 0, isboss = true },
        },
    },

-- Version 6: Whitelist-Jobs Richter, Presse, Makler
-- (Einstellung nur durch Admin/Boss, z. B. /setjobadmin)
    ['richter'] = {
        label = 'Richter Eisenach',
        type = 'justiz',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Richter', payment = 0 },
            ['1'] = { name = 'Vorsitzender Richter', payment = 0, isboss = true },
        },
    },
    ['presse'] = {
        label = 'Presse Eisenach',
        type = 'medien',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Reporter', payment = 0 },
            ['1'] = { name = 'Chefredakteur', payment = 0, isboss = true },
        },
    },
    ['makler'] = {
        label = 'Immobilienmakler Eisenach',
        type = 'immobilien',
        defaultDuty = false,
        offDutyPay = false,
        grades = {
            ['0'] = { name = 'Makler', payment = 0 },
            ['1'] = { name = 'Leitender Makler', payment = 0, isboss = true },
        },
    },
