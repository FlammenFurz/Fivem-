-- Eisenach RP v22 Bildung Plus: Kurse, Lektionen, Pruefung,
-- Zertifikate zeigen. Alles SQL, serverseitig geprueft,
-- Gebuehren nur Spielgeld, 100% Selfmade.
local TITLE = 'Bildung Eisenach RP'

local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function notify(src, msg, typ)
    if src == 0 then print(('[%s] %s'):format(TITLE, msg)) return end
    TriggerClientEvent('ox_lib:notify', src, { title = TITLE, description = msg, type = typ or 'inform' })
end
local function setting(key, fallback)
    local ok, v = pcall(function() return exports.datenbank:GetSetting(key) end)
    if ok and tonumber(v) then return tonumber(v) end
    return fallback
end
local function charName(c)
    if not c then return '?' end
    local r = MySQL.single.await(
        'SELECT firstname, lastname FROM rp_characters WHERE citizenid = ?', { c })
    if r then return ((r.firstname or '?') .. ' ' .. (r.lastname or '')):gsub('%s+$', '') end
    return c
end
local function nearPlayer(src, target, maxDist)
    local a, b = GetPlayerPed(src), GetPlayerPed(target)
    if not a or a == 0 or not b or b == 0 then return false end
    return #(GetEntityCoords(a) - GetEntityCoords(b)) <= (maxDist or 10.0)
end
local function nearestPlace(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    local pos = GetEntityCoords(ped)
    local rows = MySQL.query.await(
        'SELECT * FROM rp_education_places WHERE active = 1 ORDER BY sort_order') or {}
    local best, bestDist = nil, nil
    for _, r in ipairs(rows) do
        local dist = #(pos - vector3(tonumber(r.x) or 0.0, tonumber(r.y) or 0.0, tonumber(r.z) or 0.0))
        if not bestDist or dist < bestDist then best, bestDist = r, dist end
    end
    if best and bestDist <= (tonumber(best.radius) or setting('education_place_distance', 25)) then
        return best, bestDist
    end
    return nil, bestDist
end
local function statusLabel(status)
    local labels = {
        eingeschrieben = 'eingeschrieben', lernt = 'lernt',
        pruefungsbereit = 'pruefungsbereit', bestanden = 'bestanden',
        abgebrochen = 'abgebrochen',
    }
    return labels[status] or status or '?'
end
local function myCourses(c)
    local rows = MySQL.query.await([[
        SELECT e.*, k.label, k.lessons, k.place_label FROM rp_education_enrollments e
        JOIN rp_education_courses k ON k.course_key = e.course_key
        WHERE e.citizenid = ? ORDER BY e.updated_at DESC LIMIT 30]], { c }) or {}
    for _, r in ipairs(rows) do r.status_label = statusLabel(r.status) end
    return rows
end
local function myCertificates(c)
    return MySQL.query.await([[
        SELECT z.*, k.label FROM rp_education_certificates z
        JOIN rp_education_courses k ON k.course_key = z.course_key
        WHERE z.citizenid = ? ORDER BY z.issued_at DESC LIMIT 30]], { c }) or {}
end
local function giveItem(src, item)
    if not item or item == '' then return true end
    local ok, result = pcall(function() return exports.ox_inventory:AddItem(src, item, 1) end)
    return ok and result ~= false
end
local function showMenu(src)
    local place = nearestPlace(src)
    TriggerClientEvent('bildung_plus:menu', src, {
        place = place and place.label or 'Volkshochschule Eisenach / Gotha',
        near = place ~= nil,
    })
end

RegisterCommand('bildung', function(src) showMenu(src) end, false)

RegisterCommand('kurse', function(src)
    local rows = MySQL.query.await(
        'SELECT * FROM rp_education_courses WHERE active = 1 ORDER BY sort_order') or {}
    TriggerClientEvent('bildung_plus:courses', src, rows)
end, false)

RegisterCommand('kurseinschreiben', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local key = args[1] and args[1]:lower() or nil
    if not key then
        local rows = MySQL.query.await(
            'SELECT * FROM rp_education_courses WHERE active = 1 ORDER BY sort_order') or {}
        TriggerClientEvent('bildung_plus:courses', src, rows)
        return
    end
    local course = MySQL.single.await(
        'SELECT * FROM rp_education_courses WHERE course_key = ? AND active = 1', { key })
    if not course then notify(src, 'Unbekannter Kurs. Liste: /kurse', 'error') return end
    local open = MySQL.single.await([[
        SELECT id, status FROM rp_education_enrollments
        WHERE citizenid = ? AND course_key = ? AND status <> 'abgebrochen'
        ORDER BY id DESC LIMIT 1]], { c, key })
    if open then
        notify(src, ('%s: schon dabei (%s). Liste: /meinekurse'):format(course.label, statusLabel(open.status)), 'error')
        return
    end
    local maxActive = math.max(1, math.floor(setting('education_max_active_courses', 3)))
    local active = MySQL.single.await([[
        SELECT COUNT(*) AS n FROM rp_education_enrollments
        WHERE citizenid = ? AND status IN ('eingeschrieben','lernt','pruefungsbereit')]], { c })
    if active and tonumber(active.n) >= maxActive then
        notify(src, ('Maximal %d aktive Kurse. Erst einen abschliessen: /meinekurse'):format(maxActive), 'error')
        return
    end
    local fee = math.max(0, math.floor(tonumber(course.fee) or 0))
    if fee > 0 then
        local ok, removed = pcall(function()
            return exports.core:RemoveMoney(c, 'cash', fee, 'Bildung ' .. course.label)
        end)
        if not ok or not removed then
            notify(src, ('Nicht genug Bargeld. Kursgebuehr: %d Euro Spielgeld.'):format(fee), 'error') return
        end
    end
    local id = MySQL.insert.await([[
        INSERT INTO rp_education_enrollments
            (citizenid, course_key, status, lessons_done, exam_attempts, fee_paid)
        VALUES (?, ?, 'eingeschrieben', 0, 0, ?)]], { c, key, fee })
    if not id then
        if fee > 0 then pcall(function() return exports.core:AddMoney(c, 'cash', fee, 'Bildung Rueckbuchung') end) end
        notify(src, 'Einschreibung fehlgeschlagen, Gebuehr zurueckgebucht.', 'error') return
    end
    giveItem(src, 'kursheft')
    notify(src, ('Eingeschrieben: %s (%s Lektionen). Lektion am Kursort mit /lektion %s.')
        :format(course.label, course.lessons, key), 'success')
end, false)

RegisterCommand('meinekurse', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    TriggerClientEvent('bildung_plus:mine', src, myCourses(c))
end, false)

local function pickEnrollment(c, key)
    if key then
        return MySQL.single.await([[
            SELECT e.*, k.label, k.lessons, k.exam_pass_percent, k.reward
            FROM rp_education_enrollments e
            JOIN rp_education_courses k ON k.course_key = e.course_key
            WHERE e.citizenid = ? AND e.course_key = ?
              AND e.status IN ('eingeschrieben','lernt','pruefungsbereit')
            ORDER BY e.id DESC LIMIT 1]], { c, key })
    end
    return MySQL.single.await([[
        SELECT e.*, k.label, k.lessons, k.exam_pass_percent, k.reward
        FROM rp_education_enrollments e
        JOIN rp_education_courses k ON k.course_key = e.course_key
        WHERE e.citizenid = ? AND e.status IN ('eingeschrieben','lernt','pruefungsbereit')
        ORDER BY e.updated_at ASC LIMIT 1]], { c })
end

RegisterCommand('lektion', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = nearestPlace(src)
    if not place then
        notify(src, 'Lektion nur an der Volkshochschule Eisenach oder Gotha.', 'error') return
    end
    local key = args[1] and args[1]:lower() or nil
    local row = pickEnrollment(c, key)
    if not row then
        notify(src, 'Kein aktiver Kurs. Kurse: /kurse', 'error')
        TriggerClientEvent('bildung_plus:mine', src, myCourses(c))
        return
    end
    local lessons = math.max(1, math.floor(tonumber(row.lessons) or 1))
    local done = math.floor(tonumber(row.lessons_done) or 0)
    if done >= lessons then
        notify(src, ('Alle Lektionen fertig: %s. Pruefung: /kurspruefung %s'):format(row.label, row.course_key))
        return
    end
    local cooldown = math.max(0, math.floor(setting('education_lesson_cooldown_minutes', 5)))
    if cooldown > 0 and row.last_lesson_at then
        local wait = MySQL.single.await([[
            SELECT TIMESTAMPDIFF(MINUTE, ?, NOW()) AS minutes]], { row.last_lesson_at })
        local minutes = wait and tonumber(wait.minutes) or cooldown
        if minutes < cooldown then
            notify(src, ('Naechste Lektion in %d Minuten (Lernpause).'):format(cooldown - minutes), 'error')
            return
        end
    end
    done = done + 1
    local status = done >= lessons and 'pruefungsbereit' or 'lernt'
    MySQL.update.await([[
        UPDATE rp_education_enrollments
        SET lessons_done = ?, status = ?, last_lesson_at = NOW(), updated_at = NOW()
        WHERE id = ? AND citizenid = ?]], { done, status, row.id, c })
    if status == 'pruefungsbereit' then
        notify(src, ('Lektion %d/%d fertig: %s. Jetzt Pruefung: /kurspruefung %s')
            :format(done, lessons, row.label, row.course_key), 'success')
    else
        notify(src, ('Lektion %d/%d fertig: %s an der %s.'):format(done, lessons, row.label, place.label), 'success')
    end
end, false)

RegisterCommand('kurspruefung', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local place = nearestPlace(src)
    if not place then
        notify(src, 'Pruefung nur an der Volkshochschule Eisenach oder Gotha.', 'error') return
    end
    local key = args[1] and args[1]:lower() or nil
    local row = pickEnrollment(c, key)
    if not row then notify(src, 'Kein aktiver Kurs. Kurse: /kurse', 'error') return end
    local lessons = math.max(1, math.floor(tonumber(row.lessons) or 1))
    if math.floor(tonumber(row.lessons_done) or 0) < lessons then
        notify(src, ('Erst alle Lektionen machen: /lektion %s (%s/%s)')
            :format(row.course_key, row.lessons_done or 0, lessons), 'error')
        return
    end
    local cooldown = math.max(0, math.floor(setting('education_exam_cooldown_minutes', 15)))
    if cooldown > 0 and row.last_exam_at then
        local wait = MySQL.single.await(
            'SELECT TIMESTAMPDIFF(MINUTE, ?, NOW()) AS minutes', { row.last_exam_at })
        local minutes = wait and tonumber(wait.minutes) or cooldown
        if minutes < cooldown then
            notify(src, ('Naechste Pruefung in %d Minuten.'):format(cooldown - minutes), 'error')
            return
        end
    end
    local attempts = math.floor(tonumber(row.exam_attempts) or 0) + 1
    local passPercent = math.min(100, math.max(1, math.floor(tonumber(row.exam_pass_percent) or 70)))
    local roll = math.random(1, 100)
    if roll > passPercent then
        MySQL.update.await([[
            UPDATE rp_education_enrollments
            SET exam_attempts = ?, last_exam_at = NOW(), updated_at = NOW()
            WHERE id = ? AND citizenid = ?]], { attempts, row.id, c })
        notify(src, ('Pruefung nicht bestanden: %s (Versuch %d). Lernen und erneut: /kurspruefung %s')
            :format(row.label, attempts, row.course_key), 'error')
        return
    end
    local grade = roll <= 20 and 1 or (roll <= 45 and 2 or 3)
    local number = ('BILD-%s-%06d'):format(row.course_key:sub(1, 4):upper(), math.random(100000, 999999))
    MySQL.insert.await([[
        INSERT INTO rp_education_certificates
            (citizenid, course_key, certificate_number, grade, exam_attempts)
        VALUES (?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE grade = VALUES(grade),
            exam_attempts = VALUES(exam_attempts), issued_at = NOW()]],
        { c, row.course_key, number, grade, attempts })
    MySQL.update.await([[
        UPDATE rp_education_enrollments
        SET status = 'bestanden', exam_attempts = ?, last_exam_at = NOW(), updated_at = NOW()
        WHERE id = ? AND citizenid = ?]], { attempts, row.id, c })
    giveItem(src, 'zertifikat_bildung')
    if row.course_item and row.course_item ~= '' then giveItem(src, row.course_item) end
    giveItem(src, 'bildungsausweis')
    local reward = math.max(0, math.floor(tonumber(row.reward) or 0))
    if reward > 0 then
        pcall(function() return exports.core:AddMoney(c, 'bank', reward, 'Bildung Zertifikat ' .. row.label) end)
    end
    notify(src, ('Bestanden: %s, Note %d, Zertifikat %s.%s'):format(row.label, grade, number,
        reward > 0 and (' Foerderung %d Euro Spielgeld aufs Konto.'):format(reward) or ''), 'success')
end, false)

RegisterCommand('zertifikate', function(src)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    TriggerClientEvent('bildung_plus:certificates', src,
        { name = charName(c), certificates = myCertificates(c) })
end, false)

RegisterCommand('zertifikatzeigen', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local target = tonumber(args[1])
    if not target or target <= 0 then
        notify(src, 'Nutzung: /zertifikatzeigen SPIELER_ID', 'error') return
    end
    local tc = cid(target)
    if not tc then notify(src, 'Spieler nicht online oder Charakter nicht geladen.', 'error') return end
    if tc ~= c and not nearPlayer(src, target, setting('education_show_distance', 10)) then
        notify(src, 'Dafuer musst du in der Naehe des Spielers sein.', 'error') return
    end
    TriggerClientEvent('bildung_plus:certificates', target,
        { name = charName(c), certificates = myCertificates(c) })
    notify(src, ('Zertifikate %s gezeigt.'):format(tc == c and 'dir selbst' or charName(tc)), 'success')
end, false)

RegisterCommand('kursabbruch', function(src, args)
    local c = cid(src)
    if not c then notify(src, 'Bitte erst Charakter laden.', 'error') return end
    local key = args[1] and args[1]:lower() or nil
    if not key then notify(src, 'Nutzung: /kursabbruch KURS (Liste: /meinekurse)', 'error') return end
    local changed = MySQL.update.await([[
        UPDATE rp_education_enrollments SET status = 'abgebrochen', updated_at = NOW()
        WHERE citizenid = ? AND course_key = ?
          AND status IN ('eingeschrieben','lernt','pruefungsbereit')]], { c, key })
    notify(src, changed and changed > 0 and 'Kurs abgebrochen, Gebuehr wird nicht erstattet.'
        or 'Kein aktiver Kurs dieser Art gefunden.',
        changed and changed > 0 and 'success' or 'error')
end, false)
