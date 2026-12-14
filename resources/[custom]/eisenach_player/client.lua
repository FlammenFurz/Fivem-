
-- Gemeinsame Client-Hilfen
local function notify(msg, typ)
    lib.notify({ title = 'Eisenach RP', description = msg, type = typ or 'inform' })
end
local function blip(x, y, z, sprite, color, name, scale)
    local b = AddBlipForCoord(x, y, z)
    SetBlipSprite(b, sprite); SetBlipColour(b, color); SetBlipScale(b, scale or 0.8)
    SetBlipAsShortRange(b, true)
    BeginTextCommandSetBlipName('STRING'); AddTextComponentString(name); EndTextCommandSetBlipName(b)
    return b
end
-- Interaktionspunkt mit [E]
local function point(x, y, z, label, onUse, dist)
    CreateThread(function()
        local shown = false
        while true do
            local sleep = 800
            local c = GetEntityCoords(PlayerPedId())
            local d = #(c - vector3(x, y, z))
            if d < (dist or 25.0) then
                sleep = 0
                DrawMarker(2, x, y, z + 0.4, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.35, 0.35, 0.35, 46, 160, 67, 180, false, true, 2, false, nil, nil, false)
                if d < 2.2 then
                    if not shown then lib.showTextUI('[E] ' .. label); shown = true end
                    if IsControlJustReleased(0, 38) then onUse() end
                elseif shown then lib.hideTextUI(); shown = false end
            elseif shown then lib.hideTextUI(); shown = false end
            Wait(sleep)
        end
    end)
end

CreateThread(function()
    while not exports.eisenach_db:IsClientReady() do Wait(100) end
    Config = exports.eisenach_db:GetClientConfig('eisenach_player')
    for _, b in ipairs(Config.Banks) do
        blip(b.x, b.y, b.z, 108, 2, b.name)
        point(b.x, b.y, b.z, b.name, function() ExecuteCommand('bankmenu') end)
    end
    for _, s in ipairs(Config.Shops) do
        blip(s.x, s.y, s.z, 52, 2, s.name)
        point(s.x, s.y, s.z, s.name, function() TriggerServerEvent('eisenach_player:shop', s.id) end)
    end
    local d = Config.DrivingSchool
    point(d.x, d.y, d.z, 'Fahrschule Eisenach', function() ExecuteCommand('fahrschule') end)
    point(Config.Tuev.x, Config.Tuev.y, Config.Tuev.z, 'TÜV Eisenach', function() ExecuteCommand('tuev') end)
    for _, c in ipairs(Config.Clothing) do
        blip(c.x, c.y, c.z, 73, 6, c.name)
        point(c.x, c.y, c.z, c.name, function() ExecuteCommand('kleidung') end)
    end
end)
RegisterNetEvent('eisenach_player:shopMenu', function(shopId, items)
    local options = {}
    for _, it in ipairs(items) do
        options[#options + 1] = { title = it.label, description = string.format('%.2f Euro, Bestand %d', it.price, it.stock),
            onSelect = function()
                local methods = {
                    { 'bargeld', 'Bargeld' }, { 'ec', 'EC-Karte (ueber 50 Euro PIN)' }, { 'sepa', 'SEPA / Girokonto' },
                    { 'paypal', 'PayPal' }, { 'klarna_rechnung', 'Klarna Rechnung (30 Tage)' },
                    { 'klarna_raten', 'Klarna Ratenkauf' }, { 'visa', 'Kreditkarte Visa' },
                    { 'mastercard', 'Kreditkarte Mastercard' }, { 'nfc', 'Handy-Bezahlen NFC' }, { 'gutschein', 'Gutschein' },
                }
                local mopts = {}
                for _, m in ipairs(methods) do
                    mopts[#mopts + 1] = { title = m[2], onSelect = function()
                        if (m[1] == 'ec' or m[1] == 'nfc') and tonumber(it.price) > 50 then
                            local input = lib.inputDialog('PIN eingeben', { { type = 'input', label = 'EC-PIN (4 Ziffern)', password = true } })
                            if input and input[1] then TriggerServerEvent('eisenach_player:buy', shopId, it.item, m[1], input[1]) end
                        else TriggerServerEvent('eisenach_player:buy', shopId, it.item, m[1]) end
                    end }
                end
                lib.registerContext({ id = 'shop_pay', title = 'Bezahlen: ' .. it.label, menu = 'shop', options = mopts })
                lib.showContext('shop_pay')
            end }
    end
    lib.registerContext({ id = 'shop', title = 'Shop', options = options })
    lib.showContext('shop')
end)

-- Design (Daniel): Handy/Charakter/Inventar nur auf Aufruf.
-- Dauerhaft sichtbar ist nur das kleine moderne HUD oben rechts.
-- Tasten stehen in rp_settings (key_handy=I, key_charakter=F5, key_inventar=F2).
local phoneOpen = false
local myPhoneModel = nil
local function closePhone()
    phoneOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'phoneClose' })
end
local function togglePhone()
    if phoneOpen then closePhone() else TriggerServerEvent('eisenach_player:phoneRequest') end
end
RegisterCommand('handy_toggle', togglePhone, false)
RegisterNetEvent('eisenach_player:phoneOpen', function(data)
    phoneOpen = true
    if data.model then myPhoneModel = data.model end
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'phoneOpen', data = data })
end)
RegisterNetEvent('eisenach_player:phoneModel', function(model) myPhoneModel = model end)
RegisterNUICallback('phoneClose', function(_, cb) closePhone() cb('ok') end)
RegisterNUICallback('phoneAction', function(data, cb)
    cb('ok')
    local action = data.action
    local target = tostring(data.target or ''):gsub('[^%d%+]', '')
    if action == 'close' then closePhone()
    elseif action == 'call' and target ~= '' then ExecuteCommand('anrufen ' .. target)
    elseif action == 'sms' and target ~= '' and data.text and data.text ~= '' then
        ExecuteCommand('sms ' .. target .. ' ' .. tostring(data.text):gsub('[%c]', ' '))
    elseif action == 'inbox' then ExecuteCommand('posteingang')
    elseif action == 'calls' then ExecuteCommand('anrufe')
    elseif action == 'apps' then ExecuteCommand('apps')
    elseif action == 'leitstelle' then ExecuteCommand('leitstelle')
    elseif action == 'notruf110' then ExecuteCommand('110')
    elseif action == 'notruf112' then ExecuteCommand('112')
    elseif action == 'hangup' then ExecuteCommand('auflegen')
    end
end)
-- Eigener Klingelton des eigenen Handy-Modells bei eingehenden Anrufen
RegisterNetEvent('eisenach_behoerden:ring', function()
    if not myPhoneModel then TriggerServerEvent('eisenach_player:phoneModelRequest') end
    CreateThread(function()
        Wait(350)
        local m = myPhoneModel or {}
        SendNUIMessage({ action = 'ringtoneStart', pattern = m.pattern or '880,0,880,0,1174',
            volume = m.volume or 70, muted = m.muted or false })
    end)
end)
RegisterNetEvent('eisenach_behoerden:callState', function(_, state)
    if state == 'connected' or state == 'ended' then
        SendNUIMessage({ action = 'ringtoneStop' })
    end
end)
-- Charakter-Menue nur auf Aufruf (F5 / /charakter)
RegisterNetEvent('eisenach_player:characterMenu', function(d)
    local function euro(v) return string.format('%.0f Euro', tonumber(v) or 0) end
    local skillText = {}
    for _, sk in ipairs(d.skills or {}) do skillText[#skillText + 1] = sk.name .. ' Lv.' .. sk.level end
    local options = {
        { title = d.name, icon = 'user', iconColor = '#c9a227',
          description = 'CitizenID ' .. d.citizenid .. ' | Handy ' .. (d.phone or '-') },
        { title = 'Job: ' .. d.job, icon = 'briefcase', iconColor = '#57c46a',
          description = 'Rang ' .. d.grade .. ' | Gehalt ' .. euro(d.salary) .. '/Std.'
            .. (d.secondJob and (' | Zweitjob ' .. d.secondJob) or '') },
        { title = 'Geld', icon = 'wallet', iconColor = '#57c46a',
          description = 'Bargeld ' .. euro(d.cash) .. ' | Konto ' .. euro(d.balance) .. ' | ' .. (d.iban or '') },
        { title = 'Handy: ' .. (d.phoneModel and d.phoneModel.label or '-'),
          icon = 'mobile-screen', iconColor = '#c9a227',
          description = d.phoneModel and (d.phoneModel.color .. ' | ' .. d.phoneModel.storage
            .. ' GB | ' .. d.phoneModel.camera .. ' | Akku ' .. d.phoneModel.battery
            .. '% | Klingelton ' .. d.phoneModel.ringtone) or 'Kein Handy-Modell' },
        { title = 'SIM: ' .. (d.sim and (d.sim.provider .. ' ' .. d.sim.plan) or 'Keine SIM'),
          icon = 'sim-card', iconColor = '#57c46a',
          description = d.sim and (d.sim.type .. ' | Nummer ' .. d.sim.number .. ' | '
            .. (d.sim.type == 'prepaid' and ('Guthaben ' .. string.format('%.2f Euro', d.sim.credit))
                or (string.format('%.2f Euro/Monat', d.sim.monthlyPrice)))
            .. ' | Daten ' .. math.floor(d.sim.dataUsedMb) .. ' MB/' .. d.sim.dataGb
            .. ' GB | Empfang ' .. d.sim.networkQuality .. '%')
            or 'SIM im Handyladen kaufen (/handyladen). Notruf 110/112 geht immer.' },
        { title = 'Beduerfnisse', icon = 'heart-pulse', iconColor = '#57c46a',
          description = 'Hunger ' .. d.needs.hunger .. '% | Durst ' .. d.needs.thirst
            .. '% | Stress ' .. d.needs.stress .. '%' },
        { title = 'Lizenzen', icon = 'id-card', iconColor = '#c9a227',
          description = #(d.licenses or {}) > 0 and table.concat(d.licenses, ', ') or 'keine' },
        { title = 'Skills', icon = 'chart-line', iconColor = '#57c46a',
          description = table.concat(skillText, ' | ') },
        { title = 'Handy oeffnen (Taste I)', onSelect = function() togglePhone() end },
        { title = 'Inventar oeffnen (F2)', onSelect = function() ExecuteCommand('inventar') end },
        { title = 'Handyladen (Modelle & SIM)', description = 'Samsung, iPhone, Telekom, Vodafone, O2 und mehr',
          onSelect = function() ExecuteCommand('handyladen') end },
    }
    lib.registerContext({ id = 'charakter', title = 'Charakter - Eisenach RP', options = options })
    lib.showContext('charakter')
end)
-- Inventar nur auf Aufruf (F2 / /inventar)
RegisterCommand('inventar', function()
    local ok = pcall(function() exports.ox_inventory:openInventory() end)
    if not ok then notify('Inventar nicht verfuegbar.', 'error') end
end, false)
RegisterNetEvent('eisenach_player:waypoint', function(x, y, label)
    SetNewWaypoint(x, y) notify('Wegpunkt: ' .. (label or 'Ziel'))
end)
-- Handyladen: Modelle + SIM-Tarife aller Anbieter
RegisterNetEvent('eisenach_player:phoneShopMenu', function(data)
    local function euro(v) return string.format('%.2f Euro', tonumber(v) or 0) end
    local options = {
        { title = 'Dein Handy: ' .. data.currentLabel, icon = 'mobile-screen', iconColor = '#c9a227',
          description = 'Altes Handy wird mit ' .. data.tradeinPercent .. '% angerechnet. '
            .. (data.sim and ('SIM: ' .. data.sim.provider .. ' ' .. data.sim.plan .. ' | ' .. data.sim.number)
                or 'Keine SIM - unten Tarif waehlen.') },
        { title = 'Handy-Modelle kaufen' },
    }
    for _, m in ipairs(data.models or {}) do
        options[#options + 1] = {
            title = m.label .. (data.currentKey == m.model_key and ' [deins]' or ''),
            icon = 'mobile-screen', iconColor = m.accent,
            description = euro(m.price) .. ' | ' .. m.color .. ' | ' .. m.storage_gb .. ' GB | '
                .. m.camera .. ' | Akku ' .. m.battery_mah .. ' mAh | Klingelton ' .. m.ringtone_name,
            onSelect = function()
                lib.registerContext({ id = 'handy_kauf_' .. m.model_key, title = m.label, options = {
                    { title = 'Mit Bankkonto kaufen', description = euro(m.price) .. ' minus Altgeraet-Anrechnung',
                      onSelect = function() TriggerServerEvent('eisenach_player:buyPhone', m.model_key, 'balance') end },
                    { title = 'Mit Bargeld kaufen',
                      onSelect = function() TriggerServerEvent('eisenach_player:buyPhone', m.model_key, 'cash') end },
                } })
                lib.showContext('handy_kauf_' .. m.model_key)
            end,
        }
    end
    options[#options + 1] = { title = 'SIM-Karten: Prepaid & Vertrag (alle Anbieter)' }
    for _, plan in ipairs(data.plans or {}) do
        local priceText = plan.type == 'prepaid'
            and (euro(plan.price) .. ' mit ' .. euro(plan.credit) .. ' Guthaben')
            or (euro(plan.monthly_price) .. '/Monat, Laufzeit ' .. plan.min_term_months .. ' Monate')
        options[#options + 1] = {
            title = plan.label .. (data.sim and data.sim.planKey == plan.plan_key and ' [dein Tarif]' or ''),
            icon = 'sim-card', iconColor = plan.provider_color,
            description = plan.type .. ' | ' .. priceText .. ' | ' .. plan.data_gb .. ' GB Daten | '
                .. (plan.flat_calls == 1 and 'Telefon-Flat' or (plan.minutes .. ' Min.')) .. ' | '
                .. (plan.flat_sms == 1 and 'SMS-Flat' or (plan.sms .. ' SMS'))
                .. ' | Empfang Eisenach ' .. plan.network_quality .. '% | Vorwahl ' .. plan.prefixes,
            onSelect = function()
                lib.registerContext({ id = 'sim_kauf_' .. plan.plan_key, title = plan.label, options = {
                    { title = 'SIM kaufen (Nummer behalten)', description = 'Rufnummernmitnahme, falls du schon eine SIM hast',
                      onSelect = function() TriggerServerEvent('eisenach_player:buySim', plan.plan_key, 'balance', true) end },
                    { title = 'SIM kaufen (neue Nummer)', description = 'Neue Nummer mit Anbieter-Vorwahl ' .. plan.prefixes,
                      onSelect = function() TriggerServerEvent('eisenach_player:buySim', plan.plan_key, 'balance', false) end },
                    { title = 'Mit Bargeld kaufen (Nummer behalten)',
                      onSelect = function() TriggerServerEvent('eisenach_player:buySim', plan.plan_key, 'cash', true) end },
                } })
                lib.showContext('sim_kauf_' .. plan.plan_key)
            end,
        }
    end
    if data.sim and data.sim.type == 'prepaid' then
        options[#options + 1] = { title = 'Prepaid aufladen' }
        for _, amount in ipairs({ 10, 20, 50 }) do
            options[#options + 1] = { title = amount .. ' Euro aufladen',
                onSelect = function() TriggerServerEvent('eisenach_player:topupSim', amount, 'balance') end }
        end
    end
    if data.sim then
        options[#options + 1] = { title = 'SIM/Tarif kuendigen (/sim kuendigen)',
            description = data.sim.type == 'vertrag' and 'Vertrag endet zum Laufzeitende' or 'Prepaid sofort',
            onSelect = function() ExecuteCommand('sim kuendigen') end }
    end
    lib.registerContext({ id = 'handyladen', title = 'Handyladen Eisenach', options = options })
    lib.showContext('handyladen')
end)
CreateThread(function()
    while not exports.eisenach_db:IsClientReady() do Wait(100) end
    while not Config or not Config.Keys do Wait(100) end
    RegisterKeyMapping('handy_toggle', 'Handy oeffnen/schliessen', 'keyboard', Config.Keys.handy or 'I')
    RegisterKeyMapping('charakter', 'Charakter-Menue', 'keyboard', Config.Keys.charakter or 'F5')
    RegisterKeyMapping('inventar', 'Inventar oeffnen', 'keyboard', Config.Keys.inventar or 'F2')
    TriggerServerEvent('eisenach_player:phoneModelRequest')
    local shop = Config.PhoneShop
    if shop then
        blip(shop.x, shop.y, shop.z, 459, 2, shop.name or 'Handyladen Eisenach')
        point(shop.x, shop.y, shop.z, 'Handyladen', function() ExecuteCommand('handyladen') end)
    end
end)
