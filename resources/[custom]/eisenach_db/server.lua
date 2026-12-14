-- Eisenach RP Datenbank-Zentrale.
-- Laedt ALLE Spieldaten aus SQL in einen Cache und verteilt sie an die
-- anderen Resources (Server: Export GetConfig, Client: Sync-Event).
-- Werte aendern: in SQL aendern, dann /dbreload (Admin) oder Neustart.
local cache = nil
local ready = false

local function num(v) return tonumber(v) or 0 end

local function buildConfigs(d)
    local s = d.settings
    local function loc(key) return d.locationsByKey[key] or { x = 0.0, y = 0.0, z = 0.0, heading = 0.0, name = key } end
    local function cat(c)
        local out = {}
        for _, l in ipairs(d.locations) do
            if l.category == c then
                out[#out + 1] = { id = l.ref_id ~= '' and l.ref_id or l.loc_key, name = l.name,
                    locKey = l.loc_key, category = l.category, city = l.city_key or 'eisenach',
                    x = num(l.x), y = num(l.y), z = num(l.z), heading = num(l.heading),
                    sprite = num(l.sprite), color = num(l.color) }
            end
        end
        return out
    end
    local texts = {}
    for k, t in pairs(d.texts) do texts[k] = t end
    local announcements = {}
    for _, a in ipairs(d.announcements) do announcements[#announcements + 1] = a.body end
    local tasks = {}
    for _, t in ipairs(d.jobTasks) do tasks[t.job] = { label = t.label, reward = num(t.reward), skill = t.skill } end
    local civilJobs = {}
    for _, j in ipairs(d.jobs) do if j.type == 'civil' and j.name ~= 'arbeitslos' then civilJobs[#civilJobs + 1] = j.name end end
    local outfits = {}
    for _, o in ipairs(d.outfits) do outfits[#outfits + 1] = { name = o.name, price = num(o.price) } end
    local skills = {}
    for _, sk in ipairs(d.skills) do skills[#skills + 1] = sk.skill_key end
    local leases = {}
    for _, l in ipairs(d.leases) do leases[#leases + 1] = { id = l.lease_key, label = l.label, rent = num(l.rent) } end
    local dishes = {}
    for _, m in ipairs(d.menu) do dishes[#dishes + 1] = { name = m.name, price = num(m.price) } end
    local companyTypes = {}
    for _, t in ipairs(d.companyTypes) do companyTypes[#companyTypes + 1] = t.type_key end
    local agencies, agencyJobs = {}, {}
    for _, a in ipairs(d.agencies) do
        agencies[a.number] = { agency = a.agency, label = a.label }
        local jobs = {}
        for j in tostring(a.jobs or ''):gmatch('[^,]+') do jobs[#jobs + 1] = j end
        agencyJobs[a.agency] = jobs
    end
    local roleLimits = {}
    for _, r in ipairs(d.roleLimits) do roleLimits[r.role] = num(r.money_limit) end
    local stations = {}
    for _, st in ipairs(d.productionStations or {}) do
        stations[#stations + 1] = { key = st.station_key, job = st.job, order = num(st.sort_order),
            label = st.label, description = st.description, x = num(st.x), y = num(st.y), z = num(st.z),
            heading = num(st.heading), minGrade = num(st.min_grade), duration = num(st.duration_sec),
            reward = num(st.reward), xp = num(st.xp), skill = st.skill,
            defectChance = num(st.defect_chance), isDelivery = st.is_delivery == 1 }
    end
    -- v5 Staedte (Eisenach + Gotha), Orte je Stadt, Verbindung, Zustaendigkeiten
    local cities = {}
    for _, c in ipairs(d.cities or {}) do
        cities[#cities + 1] = { key = c.city_key, name = c.name, description = c.description,
            x = num(c.center_x), y = num(c.center_y), z = num(c.center_z),
            radius = num(c.radius), isCapital = c.is_capital == 1 }
    end
    local cityPlaces = {}
    for _, l in ipairs(d.locations) do
        if l.category ~= 'duty' and l.category ~= 'interior' and l.category ~= 'jail' then
            cityPlaces[#cityPlaces + 1] = { locKey = l.loc_key, category = l.category,
                name = l.name, city = l.city_key or 'eisenach',
                x = num(l.x), y = num(l.y), z = num(l.z),
                sprite = num(l.sprite), color = num(l.color) }
        end
    end
    local routes = {}
    for _, r in ipairs(d.transportRoutes or {}) do
        local fromLoc, toLoc = loc(r.from_loc), loc(r.to_loc)
        routes[#routes + 1] = { key = r.route_key, label = r.label, type = r.transport_type,
            fromCity = r.from_city, toCity = r.to_city, price = num(r.price),
            duration = num(r.duration_sec), driverJob = r.driver_job,
            from = { locKey = r.from_loc, name = fromLoc.name, x = num(fromLoc.x), y = num(fromLoc.y), z = num(fromLoc.z) },
            to = { locKey = r.to_loc, name = toLoc.name, x = num(toLoc.x), y = num(toLoc.y), z = num(toLoc.z) } }
    end
    local cityServices = {}
    for _, cs in ipairs(d.cityServices or {}) do
        cityServices[#cityServices + 1] = { city = cs.city_key, agency = cs.agency,
            label = cs.label, locKey = cs.loc_key, description = cs.description }
    end
    local workshops = cat('workshop')
    for _, w in ipairs(cat('workbench')) do workshops[#workshops + 1] = w end
    local restaurant = loc('restaurant')
    restaurant.dishes = dishes
    local christmas = loc('weihnachtsmarkt')
    christmas.enabled = s.christmas_market_enabled == true
    christmas.openHour = s.christmas_open_hour
    christmas.closeHour = s.christmas_close_hour
    local petshop = loc('tierheim')
    petshop.dog = s.pet_dog_price
    petshop.cat = s.pet_cat_price
    local driving = loc('fahrschule')
    driving.theoryPrice = s.driving_theory_price
    driving.practicePrice = s.driving_practice_price
    local tuev = loc('tuev')
    tuev.price = s.tuev_price
    -- v6 Design-Tasten aus rp_settings (Handy/Charakter/Inventar nur auf Aufruf)
    local keys = {
        handy = s.key_handy or 'I', charakter = s.key_charakter or 'F5',
        inventar = s.key_inventar or 'F2', hud = s.key_hud or 'F9',
        items = s.key_items or 'F6',
    }
    local impound = loc('abschlepphof')
    impound.fee = s.impound_fee
    return {
        eisenach_core = {
            ServerName = s.server_name, Spawn = loc('spawn'),
            StartBalance = s.start_balance, StartCash = s.start_cash,
            NeedsTickMinutes = s.needs_tick_minutes, HungerLoss = s.hunger_loss,
            ThirstLoss = s.thirst_loss, AnnounceMinutes = s.announce_minutes,
            Places = cat('place'), Announcements = announcements, Texts = texts,
            Cities = cities, CityPlaces = cityPlaces, TransportRoutes = routes,
            TransportTicketItem = s.transport_ticket_item,
            TransportDepartureDistance = s.transport_departure_distance,
            TransportCooldownSec = s.transport_cooldown_sec, Keys = keys,
        },
        eisenach_player = {
            StartBalance = s.start_balance, StartCash = s.start_cash,
            Banks = cat('bank'), Shops = cat('shop'), Clothing = cat('clothing'),
            DrivingSchool = driving, Tuev = tuev, Outfits = outfits, Skills = skills,
            TransferMax = s.transfer_max, Keys = keys, PhoneShop = loc('handyladen'),
        },
        eisenach_jobs = {
            StartBalance = s.start_balance, StartCash = s.start_cash,
            SalaryTickMinutes = s.salary_tick_minutes, TaskCooldownSec = s.task_cooldown_sec,
            JobCenter = loc('jobcenter'), JobCenters = cat('jobcenter'),
            DutyPoints = cat('duty'), Cities = cities, TransportRoutes = routes,
            CivilJobs = civilJobs, Tasks = tasks,
            FineMin = s.fine_min, FineMax = s.fine_max,
            OpelStations = stations, OpelShiftGoal = s.opel_shift_goal_vehicles,
            OpelShiftBonus = s.opel_shift_bonus,
            OpelQualityThreshold = s.opel_quality_bonus_threshold,
            OpelQualityBonus = s.opel_quality_bonus,
            OpelDefectPenaltyPercent = s.opel_defect_penalty_percent,
            OpelStationDistance = s.opel_station_distance,
            OpelFinishedModel = s.opel_finished_model,
        },
        eisenach_admin = {
            StartBalance = s.start_balance, StartCash = s.start_cash,
            WhitelistEnabled = s.whitelist_enabled == true, MaxMoney = s.admin_max_money,
            Jail = loc('gefaengnis'), RoleMoneyLimit = roleLimits,
            AdminCommandCooldownSec = s.admin_cooldown_sec, DiscordWebhook = '',
        },
        eisenach_vehicles = {
            StartBalance = s.start_balance, StartCash = s.start_cash,
            Dealer = loc('autohaus'), Dealers = cat('dealer'),
            Garages = cat('garage'), Impound = impound,
            FuelPricePerLiter = s.fuel_price_per_liter, RepairPrice = s.repair_price,
            GarageTransferFee = s.garage_transfer_fee, Workshop = loc('werkbank'),
            Workshops = workshops,
        },
        eisenach_housing = {
            StartBalance = s.start_balance, StartCash = s.start_cash,
            DownPaymentPercent = s.housing_down_percent, Installments = s.housing_installments,
            InterestPercent = s.housing_interest_percent, ResellBankPercent = s.housing_resell_bank_percent,
            Makler = loc('makler'), Maklers = cat('makler'), Cities = cities,
            Interior = loc('haus_innenraum'),
            EnterDistance = s.housing_enter_distance, StoragePerRoom = s.housing_storage_per_room,
            MaxFurniturePerRoom = s.housing_max_furniture_per_room, AlarmPrice = s.housing_alarm_price,
            BasePrice = s.housing_base_price, PricePerRoom = s.housing_price_per_room,
            MonthlyCostFactor = s.housing_monthly_cost_factor, FurnitureRefundPercent = s.furniture_refund_percent,
        },
        eisenach_behoerden = {
            StartBalance = s.start_balance, StartCash = s.start_cash,
            RingSeconds = s.ring_seconds, Agencies = agencies, AgencyJobs = agencyJobs,
            Jail = loc('gefaengnis'), MdtMaxNotes = s.mdt_max_notes,
            Cities = cities, CityServices = cityServices,
            OutskirtsSuffix = s.city_outskirts_suffix,
        },
        eisenach_wirtschaft = {
            StartBalance = s.start_balance, StartCash = s.start_cash,
            CompanyFee = s.company_fee, CompanyTypes = companyTypes, Leases = leases,
            Restaurant = restaurant, ChristmasMarket = christmas, PetShop = petshop,
            Workbench = loc('werkbank'), SupplyDeliveryMinutes = s.supply_delivery_minutes,
            SupplyMaxAmount = s.supply_max_amount, CompanyNpcSalePercent = s.company_npc_sale_percent,
            CompanySaleCooldownSec = s.company_sale_cooldown_sec, TipMax = s.tip_max,
            JobOfferRewardMax = s.job_offer_reward_max, CompanyPriceMax = s.company_price_max,
        },
        eisenach_items = { ServerName = s.server_name, Keys = keys },
    }
end

local function loadAll()
    local d = {}
    d.settings = {}
    for _, r in ipairs(MySQL.query.await('SELECT * FROM rp_settings') or {}) do
        if r.value_type == 'number' then d.settings[r.setting_key] = tonumber(r.value) or 0
        elseif r.value_type == 'bool' then d.settings[r.setting_key] = (r.value == '1' or r.value == 'true')
        else d.settings[r.setting_key] = r.value end
    end
    d.locations = MySQL.query.await('SELECT * FROM rp_locations WHERE active = 1 ORDER BY loc_key') or {}
    d.locationsByKey = {}
    for _, l in ipairs(d.locations) do
        l.x, l.y, l.z, l.heading = num(l.x), num(l.y), num(l.z), num(l.heading)
        d.locationsByKey[l.loc_key] = l
    end
    d.texts = {}
    for _, t in ipairs(MySQL.query.await('SELECT * FROM rp_texts') or {}) do d.texts[t.text_key] = t end
    d.announcements = MySQL.query.await('SELECT * FROM rp_announcements WHERE active = 1 ORDER BY sort_order, id') or {}
    d.jobTasks = MySQL.query.await('SELECT * FROM rp_job_tasks WHERE active = 1') or {}
    d.jobs = MySQL.query.await('SELECT name, type FROM rp_jobs') or {}
    d.outfits = MySQL.query.await('SELECT * FROM rp_outfits_catalog WHERE active = 1 ORDER BY price') or {}
    d.skills = MySQL.query.await('SELECT * FROM rp_skills_catalog WHERE active = 1 ORDER BY skill_key') or {}
    d.leases = MySQL.query.await('SELECT * FROM rp_leases_catalog WHERE active = 1 ORDER BY lease_key') or {}
    d.menu = MySQL.query.await('SELECT * FROM rp_restaurant_menu WHERE active = 1 ORDER BY sort_order, id') or {}
    d.companyTypes = MySQL.query.await('SELECT * FROM rp_company_types WHERE active = 1 ORDER BY type_key') or {}
    d.agencies = MySQL.query.await('SELECT * FROM rp_agencies') or {}
    d.roleLimits = MySQL.query.await('SELECT * FROM rp_admin_role_limits') or {}
    d.items = MySQL.query.await('SELECT * FROM rp_items WHERE active = 1 ORDER BY category, label') or {}
    local okStations, stations = pcall(function()
        return MySQL.query.await('SELECT * FROM rp_production_stations WHERE active = 1 ORDER BY job, sort_order')
    end)
    d.productionStations = okStations and stations or {}
    local okCities, cities = pcall(function()
        return MySQL.query.await('SELECT * FROM rp_cities WHERE active = 1 ORDER BY sort_order, name')
    end)
    d.cities = okCities and cities or {}
    local okRoutes, routes = pcall(function()
        return MySQL.query.await('SELECT * FROM rp_transport_routes WHERE active = 1 ORDER BY from_city, transport_type, price')
    end)
    d.transportRoutes = okRoutes and routes or {}
    local okServices, services = pcall(function()
        return MySQL.query.await('SELECT * FROM rp_city_services ORDER BY city_key, agency')
    end)
    d.cityServices = okServices and services or {}
    d.configs = buildConfigs(d)
    cache = d
    ready = true
    return d
end

CreateThread(function()
    local ok, err = pcall(loadAll)
    if ok then
        print(('[eisenach_db] Spieldaten aus SQL geladen: %d Items, %d Orte, %d Staedte, %d Linien. /dbreload zum Aktualisieren.')
            :format(#cache.items, #cache.locations, #(cache.cities or {}), #(cache.transportRoutes or {})))
    else
        print('[eisenach_db] FEHLER beim Laden (sql/04, sql/05 und sql/06 importiert?): ' .. tostring(err))
    end
end)

exports('IsReady', function() return ready end)
exports('GetConfig', function(name)
    if not cache then return nil end
    return cache.configs[name]
end)
exports('GetItems', function()
    if not cache then return {} end
    return cache.items
end)
exports('GetSetting', function(key)
    if not cache then return nil end
    return cache.settings[key]
end)

RegisterNetEvent('eisenach_db:requestSync', function()
    local src = source
    CreateThread(function()
        while not ready do Wait(200) end
        TriggerClientEvent('eisenach_db:sync', src, cache.configs)
    end)
end)

RegisterCommand('dbreload', function(src)
    if src ~= 0 and not IsPlayerAceAllowed(src, 'eisenach.admin') then
        TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = 'Nur Admins duerfen /dbreload nutzen.', type = 'error' })
        return
    end
    local ok, err = pcall(loadAll)
    if not ok then
        print('[eisenach_db] Reload fehlgeschlagen: ' .. tostring(err))
        return
    end
    TriggerEvent('eisenach_db:reloaded')
    TriggerClientEvent('eisenach_db:sync', -1, cache.configs)
    local msg = ('Datenbank neu geladen: %d Items, %d Orte, %d Staedte, %d Linien.')
        :format(#cache.items, #cache.locations, #(cache.cities or {}), #(cache.transportRoutes or {}))
    print('[eisenach_db] ' .. msg)
    if src ~= 0 then
        TriggerClientEvent('ox_lib:notify', src, { title = 'Eisenach RP', description = msg, type = 'success' })
    end
end, false)
