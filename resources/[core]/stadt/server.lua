-- Eisenach RP v8: NUR fehlende Teile, vorhandene Systeme bleiben.
-- ox_target / ox_inventory-Stashes / pma-voice-Funk / Appearance-Hinweis /
-- Fahrzeug-Schluessel+Tuning / Rechnungen / Gangs / KI-NPCs. Alles SQL.
local function setting(key, fallback)
    local ok, v = pcall(function() return exports.datenbank:GetSetting(key) end)
    if ok and v ~= nil then return v end return fallback
end
local function cid(src)
    local ok, p = pcall(function() return exports.qbx_core:GetPlayer(src) end)
    if ok and p and p.PlayerData then return p.PlayerData.citizenid end
    return nil
end
local function notify(src, msg, typ)
    TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = msg, type = typ or 'inform' })
end
local function log(category, citizenid, message)
    MySQL.insert.await('INSERT INTO rp_logs (category, citizenid, message) VALUES (?, ?, ?)', { category, citizenid, message })
end
local function euro(v) return string.format('%.2f Euro', tonumber(v) or 0) end
local function jobOf(src)
    local citizenid = cid(src)
    local ch = citizenid and MySQL.single.await('SELECT job, job_grade FROM rp_characters WHERE citizenid = ?', { citizenid })
    return ch and ch.job or 'arbeitslos', ch and tonumber(ch.job_grade) or 0
end
local function onDuty(src, job)
    local citizenid = cid(src); if not citizenid then return false end
    local pj = MySQL.single.await('SELECT on_duty FROM rp_player_jobs WHERE citizenid = ? AND job = ?', { citizenid, job })
    return pj ~= nil and tonumber(pj.on_duty) == 1
end
local function near(src, x, y, z, dist)
    local ped = GetPlayerPed(src); if ped == 0 then return false end
    return #(GetEntityCoords(ped) - vector3(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0)) <= (dist or 5.0)
end
local function ensureAccount(citizenid)
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    if not acc then
        local iban = 'DE' .. tostring(math.random(1000000000, 1999999999)) .. tostring(math.random(10000000, 99999999))
        MySQL.insert.await('INSERT INTO rp_accounts (citizenid, iban, balance, cash) VALUES (?, ?, ?, ?)',
            { citizenid, iban, tonumber(setting('start_balance', 500)) or 500, tonumber(setting('start_cash', 250)) or 250 })
        acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    end
    return acc
end
local function addMoney(citizenid, kind, amount, reason)
    amount = math.floor((tonumber(amount) or 0) * 100) / 100
    if amount <= 0 then return false end
    ensureAccount(citizenid)
    MySQL.update.await('UPDATE rp_accounts SET ' .. kind .. ' = ' .. kind .. ' + ? WHERE citizenid = ?', { amount, citizenid })
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind == 'balance' and 'einzahlung' or 'bargeld_plus', amount, acc.balance, reason or '' })
    return true
end
local function removeMoney(citizenid, kind, amount, reason)
    amount = math.floor((tonumber(amount) or 0) * 100) / 100
    if amount <= 0 then return false end
    ensureAccount(citizenid)
    local changed = MySQL.update.await('UPDATE rp_accounts SET ' .. kind .. ' = ' .. kind .. ' - ? WHERE citizenid = ? AND ' .. kind .. ' >= ?',
        { amount, citizenid, amount })
    if not changed or changed == 0 then return false end
    local acc = MySQL.single.await('SELECT * FROM rp_accounts WHERE citizenid = ?', { citizenid })
    MySQL.insert.await('INSERT INTO rp_transactions (citizenid, type, amount, balance_after, reason) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind == 'balance' and 'auszahlung' or 'bargeld_minus', -amount, acc.balance, reason or '' })
    return true
end
local function hasItem(src, item)
    local ok, count = pcall(function() return exports.ox_inventory:Search(src, 'count', item) end)
    return ok and (tonumber(count) or 0) > 0
end
local function giveItem(src, item, amount)
    if not item or item == '' then return true end
    local ok, result = pcall(function() return exports.ox_inventory:AddItem(src, item, amount or 1) end)
    return ok and result ~= false
end
local function takeItem(src, item, amount)
    local ok, result = pcall(function() return exports.ox_inventory:RemoveItem(src, item, amount or 1) end)
    return ok and result ~= false
end
local function schufa(citizenid, delta, kind, note)
    local row = MySQL.single.await('SELECT score FROM rp_credit_scores WHERE citizenid = ?', { citizenid })
    local score = row and tonumber(row.score) or tonumber(setting('schufa_start_score', 750)) or 750
    score = math.max(0, math.min(1000, score + delta))
    MySQL.insert.await('INSERT INTO rp_credit_scores (citizenid, score) VALUES (?, ?) ON DUPLICATE KEY UPDATE score = VALUES(score)', { citizenid, score })
    MySQL.insert.await('INSERT INTO rp_schufa_entries (citizenid, kind, delta, score_after, note) VALUES (?, ?, ?, ?, ?)',
        { citizenid, kind, delta, score, note or '' })
    return score
end

-- Sync: Target-Punkte + NPCs an Clients (Labels aus SQL)
local function syncTo(src)
    local points = MySQL.query.await([[SELECT t.point_key, t.label, t.icon, t.action_key, t.command_hint, t.radius,
        l.x, l.y, l.z, l.name AS loc_name FROM rp_target_points t
        JOIN rp_locations l ON l.loc_key = t.loc_key WHERE t.active = 1 AND l.active = 1]]) or {}
    local npcs = MySQL.query.await('SELECT * FROM rp_npc_defs WHERE active = 1') or {}
    TriggerClientEvent('stadt:sync', src, points, npcs, setting('target_enabled', true) == true)
end
RegisterNetEvent('stadt:requestSync', function() syncTo(source) end)
AddEventHandler('datenbank:reloaded', function() syncTo(-1) end)
RegisterCommand('zielpunkte', function(src) syncTo(src); notify(src, 'Zielpunkte neu geladen. Auge/Alt oder [E] am Ort.', 'success') end, false)

-- Stashes bei ox_inventory registrieren (Definitionen aus SQL)
local function registerStashes()
    local rows = MySQL.query.await('SELECT * FROM rp_stashes WHERE active = 1') or {}
    for _, s in ipairs(rows) do
        pcall(function()
            exports.ox_inventory:RegisterStash(s.stash_key, s.label, tonumber(s.slots) or 50,
                tonumber(s.max_weight) or 100000, s.stash_type == 'haus' and s.owner_ref or nil)
        end)
    end
    return #rows
end
CreateThread(function() Wait(3000); print(('[stadt] %d Stashes aus SQL registriert.'):format(registerStashes())) end)

local function openStash(src, stash)
    if stash.job_required ~= '' then
        local job = jobOf(src)
        if job ~= stash.job_required or not onDuty(src, job) then
            notify(src, 'Nur ' .. stash.job_required .. ' im Dienst.', 'error'); return
        end
    end
    if stash.loc_key ~= '' then
        local loc = MySQL.single.await('SELECT * FROM rp_locations WHERE loc_key = ?', { stash.loc_key })
        if loc and not near(src, loc.x, loc.y, loc.z, 8.0) then notify(src, 'Du musst am Lagerort sein.', 'error'); return end
    end
    local ok = pcall(function() exports.ox_inventory:forceOpenInventory(src, 'stash', stash.stash_key) end)
    if not ok then
        local items = MySQL.query.await('SELECT * FROM rp_stash_items WHERE stash_key = ? AND amount > 0', { stash.stash_key }) or {}
        local lines = {}
        for _, it in ipairs(items) do lines[#lines + 1] = it.item .. ' x' .. it.amount end
        notify(src, stash.label .. ': ' .. (#lines > 0 and table.concat(lines, ', ') or 'leer') .. ' (ox_inventory nicht aktiv)', 'inform')
    end
end
RegisterCommand('lager', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local key = args[1]
    if key then
        local stash = MySQL.single.await('SELECT * FROM rp_stashes WHERE stash_key = ? AND active = 1', { key })
        if stash then openStash(src, stash) else notify(src, 'Lager nicht gefunden.', 'error') end
        return
    end
    -- Haus-Lager des eigenen Hauses in der Naehe
    local houses = MySQL.query.await('SELECT * FROM rp_houses WHERE owner_citizenid = ?', { citizenid }) or {}
    for _, h in ipairs(houses) do
        if near(src, h.x, h.y, h.z, 15.0) then
            local stashKey = 'haus_' .. h.id
            MySQL.insert.await([[INSERT INTO rp_stashes (stash_key,stash_type,owner_ref,label,slots,max_weight)
                VALUES (?, 'haus', ?, ?, 80, 200000) ON DUPLICATE KEY UPDATE label = VALUES(label)]],
                { stashKey, citizenid, 'Hauslager ' .. h.address })
            registerStashes()
            openStash(src, MySQL.single.await('SELECT * FROM rp_stashes WHERE stash_key = ?', { stashKey }))
            return
        end
    end
    notify(src, 'Kein eigenes Haus in der Naehe. /lager STASHKEY oder /gang lager.', 'error')
end, false)
RegisterCommand('assevaten', function(src)
    local stash = MySQL.single.await("SELECT * FROM rp_stashes WHERE stash_key = 'polizei_assevaten_eisenach'")
    if stash then openStash(src, stash) end
end, false)

-- Funk (pma-voice): Kanaele aus SQL, nur Job im Dienst (+ Funkgeraet)
local radioOf = {}
RegisterCommand('funkkanaele', function(src)
    local rows = MySQL.query.await('SELECT * FROM rp_radio_channels WHERE active = 1 ORDER BY channel') or {}
    local lines = {}
    for _, r in ipairs(rows) do lines[#lines + 1] = r.channel .. ' = ' .. r.label end
    notify(src, table.concat(lines, ' | '), 'inform')
end, false)
RegisterCommand('funk', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    if (args[1] or '') == 'aus' then
        radioOf[src] = nil
        TriggerClientEvent('stadt:radio', src, 0)
        notify(src, 'Funk aus.', 'inform'); return
    end
    local channel = tonumber(args[1])
    local row = channel and MySQL.single.await('SELECT * FROM rp_radio_channels WHERE channel = ? AND active = 1', { channel })
    if not row then notify(src, '/funk KANAL (Liste: /funkkanaele) oder /funk aus', 'error'); return end
    local job = jobOf(src)
    local allowed = row.job == '' or row.job == job
        or (row.job == 'leitstelle' and (job == 'police' or job == 'ambulance' or job == 'feuerwehr'))
    if not allowed then notify(src, 'Kanal ' .. channel .. ' ist fuer ' .. row.job .. '.', 'error'); return end
    if row.job ~= '' and not onDuty(src, job) then notify(src, 'Erst Dienst beginnen: /dienst', 'error'); return end
    if setting('funk_requires_item', true) == true and not hasItem(src, 'funkgeraet') then
        notify(src, 'Du brauchst ein Funkgeraet.', 'error'); return
    end
    radioOf[src] = channel
    TriggerClientEvent('stadt:radio', src, channel)
    MySQL.insert.await('INSERT INTO rp_radio_log (citizenid, channel, action) VALUES (?, ?, ?)', { citizenid, channel, 'beitritt' })
    notify(src, 'Funk: ' .. row.label .. ' (Kanal ' .. channel .. ')', 'success')
end, false)
AddEventHandler('playerDropped', function() radioOf[source] = nil end)

-- KI-NPCs: Dialoge/Quests/Shop aus SQL; optionale KI-API nur serverseitig
local function npcNear(src)
    local rows = MySQL.query.await('SELECT * FROM rp_npc_defs WHERE active = 1') or {}
    for _, n in ipairs(rows) do if near(src, n.x, n.y, n.z, 4.0) then return n end end
    return nil
end
local function npcMenu(src, npc)
    local dialogs = MySQL.query.await('SELECT * FROM rp_npc_dialogs WHERE npc_key = ? ORDER BY sort_order', { npc.npc_key }) or {}
    local quests = MySQL.query.await('SELECT * FROM rp_npc_quests WHERE npc_key = ? AND active = 1', { npc.npc_key }) or {}
    local shop = MySQL.query.await([[SELECT s.*, i.label FROM rp_npc_shop_items s
        JOIN rp_items i ON i.item_key = s.item WHERE s.npc_key = ?]], { npc.npc_key }) or {}
    TriggerClientEvent('stadt:npcMenu', src, npc, dialogs, quests, shop)
end
RegisterCommand('npc', function(src)
    local npc = npcNear(src)
    if not npc then notify(src, 'Kein NPC in der Naehe. NPCs stehen an Rathaus, Bahnhof, Markt und Schloss.', 'error'); return end
    npcMenu(src, npc)
end, false)
RegisterNetEvent('stadt:npcTalk', function(npcKey)
    local src = source
    local npc = MySQL.single.await('SELECT * FROM rp_npc_defs WHERE npc_key = ? AND active = 1', { npcKey })
    if npc and near(src, npc.x, npc.y, npc.z, 5.0) then npcMenu(src, npc) end
end)
RegisterNetEvent('stadt:npcQuest', function(questKey)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local quest = MySQL.single.await('SELECT * FROM rp_npc_quests WHERE quest_key = ? AND active = 1', { questKey })
    if not quest then return end
    local npc = MySQL.single.await('SELECT * FROM rp_npc_defs WHERE npc_key = ?', { quest.npc_key })
    if not npc or not near(src, npc.x, npc.y, npc.z, 5.0) then return end
    local progress = MySQL.single.await('SELECT * FROM rp_npc_quest_progress WHERE citizenid = ? AND quest_key = ?', { citizenid, questKey })
    if progress and progress.status == 'aktiv' then
        -- Abschluss: Zielort besucht? (naehe zum Ziel ODER Rueckmeldung beim NPC nach Zielbesuch)
        local target = quest.target_loc_key ~= '' and MySQL.single.await('SELECT * FROM rp_locations WHERE loc_key = ?', { quest.target_loc_key })
        local dist = tonumber(setting('npc_quest_distance', 25)) or 25
        if target and not near(src, target.x, target.y, target.z, dist) and not progress.visited then
            notify(src, 'Quest-Ziel noch nicht erreicht: ' .. quest.label, 'error')
            TriggerClientEvent('stadt:waypoint', src, target.x, target.y, quest.label)
            return
        end
        MySQL.update.await("UPDATE rp_npc_quest_progress SET status = 'fertig', finished_at = NOW() WHERE citizenid = ? AND quest_key = ?", { citizenid, questKey })
        if tonumber(quest.reward_money) > 0 then addMoney(citizenid, 'balance', tonumber(quest.reward_money), 'Quest ' .. quest.label) end
        if quest.reward_item ~= '' then giveItem(src, quest.reward_item, tonumber(quest.reward_amount) or 1) end
        notify(src, 'Quest fertig: ' .. quest.label .. ' (+' .. euro(quest.reward_money) .. ')', 'success')
        log('quest', citizenid, quest.label)
        return
    end
    if progress and progress.status == 'fertig' and progress.finished_at then
        notify(src, 'Quest schon erledigt. Cooldown: ' .. quest.cooldown_hours .. ' Stunden.', 'error'); return
    end
    MySQL.insert.await([[INSERT INTO rp_npc_quest_progress (citizenid, quest_key, status, visited) VALUES (?, ?, 'aktiv', 0)
        ON DUPLICATE KEY UPDATE status = 'aktiv', visited = 0, started_at = NOW(), finished_at = NULL]], { citizenid, questKey })
    giveItem(src, 'quest_marke', 1)
    notify(src, 'Quest angenommen: ' .. quest.label .. ' - ' .. quest.description, 'success')
    local target = quest.target_loc_key ~= '' and MySQL.single.await('SELECT * FROM rp_locations WHERE loc_key = ?', { quest.target_loc_key })
    if target then TriggerClientEvent('stadt:waypoint', src, target.x, target.y, quest.label) end
end)
RegisterNetEvent('stadt:npcShop', function(npcKey, item, buy)
    local src = source; local citizenid = cid(src); if not citizenid then return end
    local npc = MySQL.single.await('SELECT * FROM rp_npc_defs WHERE npc_key = ? AND active = 1', { npcKey })
    local row = MySQL.single.await('SELECT * FROM rp_npc_shop_items WHERE npc_key = ? AND item = ?', { npcKey, item })
    if not npc or not row or not near(src, npc.x, npc.y, npc.z, 5.0) then return end
    if buy then
        if tonumber(row.buy_price) <= 0 then return end
        if not removeMoney(citizenid, 'cash', tonumber(row.buy_price), 'NPC-Kauf ' .. item) then
            notify(src, 'Nicht genug Bargeld: ' .. euro(row.buy_price), 'error'); return
        end
        if not giveItem(src, item, 1) then addMoney(citizenid, 'cash', tonumber(row.buy_price), 'NPC-Kauf Rueckbuchung'); return end
        notify(src, item .. ' gekauft fuer ' .. euro(row.buy_price), 'success')
    else
        if tonumber(row.sell_price) <= 0 then return end
        if not takeItem(src, item, 1) then notify(src, 'Item nicht im Inventar.', 'error'); return end
        addMoney(citizenid, 'cash', tonumber(row.sell_price), 'NPC-Verkauf ' .. item)
        notify(src, item .. ' verkauft fuer ' .. euro(row.sell_price), 'success')
    end
end)
RegisterCommand('quests', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local rows = MySQL.query.await([[SELECT q.label, p.status FROM rp_npc_quest_progress p
        JOIN rp_npc_quests q ON q.quest_key = p.quest_key WHERE p.citizenid = ?]], { citizenid }) or {}
    if #rows == 0 then notify(src, 'Keine Quests. Sprich mit NPCs: /npc', 'inform'); return end
    local lines = {}
    for _, r in ipairs(rows) do lines[#lines + 1] = r.label .. ' (' .. r.status .. ')' end
    notify(src, table.concat(lines, ' | '), 'inform')
end, false)
-- Optionale KI-Antwort: nur wenn in SQL aktiviert UND Convar serverseitig gesetzt.
-- Kein Key im Client, keine Anfrage ohne Aktivierung. Fallback: SQL-Dialoge.
RegisterCommand('npcfrage', function(src, args)
    local npc = npcNear(src)
    if not npc then notify(src, 'Kein NPC in der Naehe.', 'error'); return end
    local question = table.concat(args, ' '):lower()
    local dialogs = MySQL.query.await('SELECT * FROM rp_npc_dialogs WHERE npc_key = ? ORDER BY sort_order', { npc.npc_key }) or {}
    for _, d in ipairs(dialogs) do
        if d.keyword ~= '' and question:find(d.keyword, 1, true) then
            notify(src, npc.name .. ': ' .. d.answer, 'inform'); return
        end
    end
    if setting('npc_ai_enabled', false) == true and GetConvar('eisenach_npc_ai_key', '') ~= '' then
        notify(src, npc.name .. ': Dazu kann ich dir gerade nichts sagen. Frag mich nach: '
            .. table.concat((function() local k = {} for _, d in ipairs(dialogs) do k[#k + 1] = d.keyword end return k end)(), ', '), 'inform')
    else
        notify(src, npc.name .. ': ' .. npc.greeting, 'inform')
    end
end, false)

-- Appearance/Multicharacter: nur Integration, Outfits bleiben aus SQL
RegisterCommand('aussehen', function(src)
    if GetResourceState('illenium-appearance') == 'started' then
        TriggerClientEvent('stadt:appearance', src)
    else
        notify(src, 'Charakter-Editor: illenium-appearance per txAdmin-Rezept installieren. Outfits: /kleidung, /outfit.', 'inform')
    end
end, false)

-- Quest-Ziele als besucht markieren (alle 20 Sekunden, nur aktive Quests)
CreateThread(function()
    while true do
        Wait(20000)
        local rows = MySQL.query.await([[SELECT p.citizenid, p.quest_key, l.x, l.y, l.z
            FROM rp_npc_quest_progress p JOIN rp_npc_quests q ON q.quest_key = p.quest_key
            JOIN rp_locations l ON l.loc_key = q.target_loc_key
            WHERE p.status = 'aktiv' AND p.visited = 0]]) or {}
        if #rows > 0 then
            local dist = tonumber(setting('npc_quest_distance', 25)) or 25
            for _, src in ipairs(GetPlayers()) do
                local citizenid = cid(tonumber(src))
                if citizenid then
                    for _, r in ipairs(rows) do
                        if r.citizenid == citizenid and near(tonumber(src), r.x, r.y, r.z, dist) then
                            MySQL.update.await('UPDATE rp_npc_quest_progress SET visited = 1 WHERE citizenid = ? AND quest_key = ?',
                                { citizenid, r.quest_key })
                            notify(tonumber(src), 'Quest-Ziel erreicht! Melde dich beim Questgeber zurueck (/npc).', 'success')
                        end
                    end
                end
            end
        end
    end
end)


-- Job-Ketten fuer alle Jobs (wie Opel, generisch aus SQL)
local function chainStep(job, order)
    return MySQL.single.await('SELECT * FROM rp_job_chain_steps WHERE job = ? AND sort_order = ? AND active = 1', { job, order })
end
local function chainProgress(citizenid, job)
    MySQL.insert.await('INSERT IGNORE INTO rp_job_chain_progress (citizenid, job) VALUES (?, ?)', { citizenid, job })
    return MySQL.single.await('SELECT * FROM rp_job_chain_progress WHERE citizenid = ? AND job = ?', { citizenid, job })
end
RegisterCommand('kette', function(src, args)
    local citizenid = cid(src); if not citizenid then return end
    local job, grade = jobOf(src)
    if job == 'opel' then notify(src, 'Opel-Kette: /opel und /opelstatus.', 'inform'); return end
    local chain = MySQL.single.await('SELECT * FROM rp_job_chains WHERE job = ? AND active = 1', { job })
    if not chain then notify(src, 'Fuer deinen Job gibt es keine Kette. Erst Job annehmen (/jobcenter oder /fraktion).', 'error'); return end
    if not onDuty(src, job) then notify(src, 'Erst Dienst beginnen: /dienst', 'error'); return end
    local progress = chainProgress(citizenid, job)
    local step = chainStep(job, tonumber(progress.current_step) or 1)
    if not step then
        MySQL.update.await('UPDATE rp_job_chain_progress SET current_step = 1 WHERE citizenid = ? AND job = ?', { citizenid, job })
        step = chainStep(job, 1)
    end
    local loc = step.loc_key ~= '' and MySQL.single.await('SELECT * FROM rp_locations WHERE loc_key = ?', { step.loc_key })
    if args[1] == 'fertig' then
        if grade < (tonumber(step.min_grade) or 0) then notify(src, 'Rang zu niedrig fuer diesen Schritt.', 'error'); return end
        if loc and not near(src, loc.x, loc.y, loc.z, 12.0) then
            notify(src, 'Du musst am Schritt-Ort sein: ' .. (loc.name or step.loc_key), 'error')
            TriggerClientEvent('stadt:waypoint', src, loc.x, loc.y, step.label)
            return
        end
        if not progress.step_started_at then
            MySQL.update.await('UPDATE rp_job_chain_progress SET step_started_at = NOW() WHERE citizenid = ? AND job = ?', { citizenid, job })
            notify(src, step.label .. ' laeuft (' .. step.duration_sec .. ' Sek.). Danach /kette fertig.', 'inform')
            TriggerClientEvent('stadt:chainProgress', src, step.label, tonumber(step.duration_sec) or 30)
            return
        end
        local elapsed = MySQL.single.await('SELECT TIMESTAMPDIFF(SECOND, step_started_at, NOW()) AS s FROM rp_job_chain_progress WHERE citizenid = ? AND job = ?', { citizenid, job })
        if elapsed and tonumber(elapsed.s) < (tonumber(step.duration_sec) or 30) then
            notify(src, 'Noch ' .. ((tonumber(step.duration_sec) or 30) - tonumber(elapsed.s)) .. ' Sekunden arbeiten.', 'warning'); return
        end
        local reward = tonumber(step.reward) or 0
        local rating = nil
        if tonumber(chain.rating_enabled) == 1 then
            rating = math.max(1, math.min(5, math.random(3, 5) + (grade >= 2 and 1 or 0)))
            reward = reward + rating * 5
            MySQL.insert.await([[INSERT INTO rp_job_ratings (citizenid, job, rating_sum, rating_count) VALUES (?, ?, ?, 1)
                ON DUPLICATE KEY UPDATE rating_sum = rating_sum + VALUES(rating_sum), rating_count = rating_count + 1]],
                { citizenid, job, rating })
        end
        addMoney(citizenid, 'balance', reward, 'Job-Kette ' .. chain.label .. ': ' .. step.label)
        MySQL.insert.await('INSERT INTO rp_job_chain_log (citizenid, job, step_key, reward, rating) VALUES (?, ?, ?, ?, ?)',
            { citizenid, job, step.step_key, reward, rating })
        local nextStep = chainStep(job, (tonumber(step.sort_order) or 1) + 1)
        if nextStep then
            MySQL.update.await('UPDATE rp_job_chain_progress SET current_step = ?, step_started_at = NULL WHERE citizenid = ? AND job = ?',
                { nextStep.sort_order, citizenid, job })
            notify(src, step.label .. ' fertig (+' .. euro(reward) .. (rating and (', Fahrgast-Bewertung ' .. rating .. '/5 Sterne') or '')
                .. '). Naechster Schritt: ' .. nextStep.label .. ' (/kette)', 'success')
        else
            local shift = (tonumber(progress.shift_completed) or 0) + 1
            local bonus = 0
            if shift >= (tonumber(chain.shift_goal) or 3) and tonumber(progress.shift_bonus_paid) ~= 1 then
                bonus = tonumber(chain.shift_bonus) or 0
                addMoney(citizenid, 'balance', bonus, 'Schichtbonus ' .. chain.label)
            end
            MySQL.update.await([[UPDATE rp_job_chain_progress SET current_step = 1, step_started_at = NULL,
                chains_completed = chains_completed + 1, shift_completed = ?, shift_bonus_paid = ?
                WHERE citizenid = ? AND job = ?]],
                { shift, bonus > 0 and 1 or tonumber(progress.shift_bonus_paid) or 0, citizenid, job })
            notify(src, 'Kette fertig: ' .. chain.label .. ' (+' .. euro(reward)
                .. (bonus > 0 and (', Schichtbonus +' .. euro(bonus)) or '') .. '). Neue Kette: /kette', 'success')
        end
        log('jobkette', citizenid, job .. ' ' .. step.step_key)
        return
    end
    notify(src, chain.label .. ' - Schritt ' .. step.sort_order .. ': ' .. step.label
        .. ' (' .. step.duration_sec .. ' Sek., ' .. euro(step.reward) .. '). Am Ort: /kette fertig', 'inform')
    if loc then TriggerClientEvent('stadt:waypoint', src, loc.x, loc.y, step.label) end
end, false)

-- Handy-Apps vertieft: aktuelle Daten aus SQL in einem Menue
RegisterCommand('handyapps', function(src)
    local citizenid = cid(src); if not citizenid then return end
    local apps = MySQL.query.await('SELECT * FROM rp_phone_apps WHERE active = 1 ORDER BY sort_order') or {}
    local acc = ensureAccount(citizenid)
    local calls = MySQL.query.await([[SELECT * FROM rp_phone_calls WHERE from_citizenid = ? OR to_citizenid = ?
        ORDER BY id DESC LIMIT 5]], { citizenid, citizenid }) or {}
    local sms = MySQL.query.await([[SELECT * FROM rp_phone_messages WHERE from_citizenid = ? OR to_citizenid = ?
        ORDER BY id DESC LIMIT 5]], { citizenid, citizenid }) or {}
    local ads = MySQL.query.await('SELECT * FROM rp_classifieds ORDER BY id DESC LIMIT 5') or {}
    local news = MySQL.query.await('SELECT * FROM rp_news ORDER BY id DESC LIMIT 5') or {}
    local offers = MySQL.query.await('SELECT * FROM rp_job_offers ORDER BY id DESC LIMIT 5') or {}
    local job = jobOf(src)
    local divera = {}
    if job == 'feuerwehr' or job == 'ambulance' then
        divera = MySQL.query.await('SELECT * FROM rp_pager_alerts WHERE faction = ? ORDER BY id DESC LIMIT 5',
            { job == 'feuerwehr' and 'feuerwehr' or 'rettung' }) or {}
    end
    TriggerClientEvent('stadt:handyApps', src, {
        apps = apps, balance = acc.balance, cash = acc.cash, calls = calls, sms = sms,
        ads = ads, news = news, offers = offers, divera = divera,
    })
end, false)
