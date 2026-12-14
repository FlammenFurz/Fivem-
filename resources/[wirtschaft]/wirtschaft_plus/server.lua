-- Eisenach RP v15 Wirtschaft Plus: Dauerauftrag, Sparkonto, Versicherung, Steuer, Kreditrechner, Versteigerung
-- Alles SQL, serverseitig geprueft, 100% Selfmade, kein echtes Geld/Krypto.
local TITLE = 'Wirtschaft Plus Eisenach RP'

local function cid(src) local ok,p=pcall(function() return exports.qbx_core:GetPlayer(src) end); if ok and p and p.PlayerData then return p.PlayerData.citizenid end; return nil end
local function jobOf(src) local ok,p=pcall(function() return exports.qbx_core:GetPlayer(src) end); if ok and p and p.PlayerData and p.PlayerData.job then return p.PlayerData.job.name, tonumber(p.PlayerData.job.grade and p.PlayerData.job.grade.level) or 0 end; return 'arbeitslos',0 end
local function notify(src,msg,typ) TriggerClientEvent('ox_lib:notify',src,{title=TITLE,description=msg,type=typ or 'inform'}) end
local function setting(key,fb) local ok,v=pcall(function() return exports.datenbank:GetSetting(key) end); local n=ok and tonumber(v) or nil; return n or fb end
local function onDuty(src,job) local c=cid(src); if not c then return false end; local j=jobOf(src); if job and j~=job then return false end; local r=MySQL.single.await('SELECT on_duty FROM rp_player_jobs WHERE citizenid=? AND job=?',{c,j}); return r and tonumber(r.on_duty)==1 end
local function isAce(src,ace) return src==0 or IsPlayerAceAllowed(src,ace) end
local function debit(src,amount,reason)
  local c=cid(src); amount=math.floor(tonumber(amount) or 0); if not c or amount<=0 then return false end
  local changed=MySQL.update.await('UPDATE rp_accounts SET balance=balance-? WHERE citizenid=? AND balance>=?',{amount,c,amount})
  if changed and changed>0 then local bal=MySQL.scalar.await('SELECT balance FROM rp_accounts WHERE citizenid=?',{c}); MySQL.insert.await('INSERT INTO rp_transactions (citizenid,type,amount,balance_after,reason) VALUES (?,?,?,?,?)',{c,'ausgabe',-amount,bal or 0,reason or TITLE}); return true end; return false end
local function credit(src,amount,reason)
  local c=cid(src); amount=math.floor(tonumber(amount) or 0); if not c or amount<=0 then return false end
  MySQL.update.await('UPDATE rp_accounts SET balance=balance+? WHERE citizenid=?',{amount,c})
  local bal=MySQL.scalar.await('SELECT balance FROM rp_accounts WHERE citizenid=?',{c}); MySQL.insert.await('INSERT INTO rp_transactions (citizenid,type,amount,balance_after,reason) VALUES (?,?,?,?,?)',{c,'einnahme',amount,bal or 0,reason or TITLE}); return true end
local function balance(src) local c=cid(src); if not c then return 0 end; return tonumber(MySQL.scalar.await('SELECT balance FROM rp_accounts WHERE citizenid=?',{c})) or 0 end
local function charName(c) local r=c and MySQL.single.await('SELECT firstname,lastname FROM rp_characters WHERE citizenid=?',{c}); if r then return (r.firstname or '?')..' '..(r.lastname or '') end; return c or '?' end
local function coords(src) local ped=GetPlayerPed(src); if ped==0 then return 0.0,0.0,0.0 end; local v=GetEntityCoords(ped); return v.x,v.y,v.z end

RegisterCommand('dauerauftrag',function(src,args)
 local c=cid(src)
 if args[1]=='neu' and args[2] and args[3] then local amount=math.floor(tonumber(args[3]) or 0); if amount<=0 then notify(src,'Betrag ungueltig.','error') return end
  local id=MySQL.insert.await('INSERT INTO rp_standing_orders (citizenid,iban,amount,note) VALUES (?,?,?,?)',{c,args[2],amount,table.concat(args,' ',4)}); notify(src,'Dauerauftrag #'..id..' angelegt: '..amount..' EUR monatlich.','success'); return end
 if args[1]=='loeschen' and args[2] then MySQL.update.await('UPDATE rp_standing_orders SET active=0 WHERE id=? AND citizenid=?',{tonumber(args[2]),c}); notify(src,'Dauerauftrag geloescht.','success'); return end
 local rows=MySQL.query.await('SELECT * FROM rp_standing_orders WHERE citizenid=? AND active=1',{c}) or {}
 notify(src,'Dauerauftraege: '..#rows); for _,r in ipairs(rows) do notify(src,('#%d an %s: %s EUR %s'):format(r.id,r.iban,r.amount,r.note or '')) end
 notify(src,'/dauerauftrag neu IBAN BETRAG NOTIZ')
end,false)
RegisterCommand('sparkonto',function(src,args)
 local c=cid(src); local row=MySQL.single.await('SELECT balance FROM rp_savings WHERE citizenid=?',{c}); local bal=row and tonumber(row.balance) or 0
 local amount=math.floor(tonumber(args[2]) or 0)
 if args[1]=='einzahlen' and amount>0 then if debit(src,amount,'Sparkonto Einzahlung') then MySQL.query.await('INSERT INTO rp_savings (citizenid,balance) VALUES (?,?) ON DUPLICATE KEY UPDATE balance=balance+VALUES(balance)',{c,amount}); notify(src,'Eingezahlt. Sparkonto: '..(bal+amount)..' EUR','success') else notify(src,'Nicht genug Guthaben.','error') end; return end
 if args[1]=='abheben' and amount>0 and amount<=bal then MySQL.update.await('UPDATE rp_savings SET balance=balance-? WHERE citizenid=? AND balance>=?',{amount,c,amount}); credit(src,amount,'Sparkonto Abhebung'); notify(src,'Abgehoben. Sparkonto: '..(bal-amount)..' EUR','success'); return end
 notify(src,('Sparkonto: %s EUR, Zinsen %s%% p.a. /sparkonto einzahlen|abheben BETRAG'):format(bal,setting('savings_interest_pct',2)))
end,false)
RegisterCommand('versicherung',function(src,args)
 local c=cid(src); local kinds={auto=80,haus=120,leben=60,rechtsschutz=45}
 if args[1] and kinds[args[1]] then local premium=kinds[args[1]]
  if debit(src,premium,'Versicherung '..args[1]) then MySQL.query.await('INSERT INTO rp_insurances (citizenid,kind,premium,active_until) VALUES (?,?,?,DATE_ADD(NOW(),INTERVAL 30 DAY)) ON DUPLICATE KEY UPDATE premium=VALUES(premium),active_until=VALUES(active_until)',{c,args[1],premium})
   notify(src,'Versicherung '..args[1]..' aktiv fuer 30 Tage, '..premium..' EUR.','success') else notify(src,'Nicht genug Guthaben.','error') end; return end
 local rows=MySQL.query.await('SELECT kind,premium,active_until FROM rp_insurances WHERE citizenid=? AND active_until>=NOW()',{c}) or {}
 notify(src,'Aktive Versicherungen: '..#rows); for _,r in ipairs(rows) do notify(src,r.kind..' bis '..tostring(r.active_until)) end
 notify(src,'Abschliessen: /versicherung auto|haus|leben|rechtsschutz')
end,false)
RegisterCommand('steuer',function(src)
 local c=cid(src); local income=MySQL.scalar.await("SELECT COALESCE(SUM(amount),0) FROM rp_transactions WHERE citizenid=? AND amount>0 AND created_at>=DATE_SUB(NOW(),INTERVAL 30 DAY)",{c}) or 0
 local pct=setting('income_tax_pct',10); local tax=math.floor(tonumber(income)*pct/100)
 notify(src,('Einkommen 30 Tage: %s EUR, Steuersatz %s%%, Steuer ca. %s EUR (nur Anzeige, Abbuchung per /steuerzahlen)'):format(income,pct,tax))
end,false)
RegisterCommand('steuerzahlen',function(src)
 local c=cid(src); local income=MySQL.scalar.await("SELECT COALESCE(SUM(amount),0) FROM rp_transactions WHERE citizenid=? AND amount>0 AND created_at>=DATE_SUB(NOW(),INTERVAL 30 DAY)",{c}) or 0
 local tax=math.max(0,math.floor(tonumber(income)*setting('income_tax_pct',10)/100))
 if tax==0 then notify(src,'Keine Steuer offen.','success'); return end
 if debit(src,tax,'Einkommensteuer') then MySQL.insert.await('INSERT INTO rp_tax_log (citizenid,income,tax) VALUES (?,?,?)',{c,income,tax}); notify(src,'Steuer bezahlt: '..tax..' EUR','success') else notify(src,'Nicht genug Guthaben fuer '..tax..' EUR Steuer.','error') end
end,false)
RegisterCommand('kreditrechner',function(src,args)
 local amount=tonumber(args[1]) or 10000; local months=tonumber(args[2]) or 12; local rate=setting('loan_interest_pct',6)
 local total=amount*(1+rate/100*months/12); notify(src,('Kredit %s EUR ueber %d Monate bei %s%%: gesamt ca. %d EUR, Rate ca. %d EUR/Monat. Abschluss: /kredit'):format(amount,months,rate,math.floor(total),math.floor(total/months)))
end,false)
RegisterCommand('versteigerung',function(src,args)
 local c=cid(src)
 if args[1]=='bieten' and args[2] and args[3] then local row=MySQL.single.await("SELECT * FROM rp_auctions_plus WHERE id=? AND status='offen' AND ends_at>=NOW()",{tonumber(args[2])})
  local bid=math.floor(tonumber(args[3]) or 0); if not row or bid<=tonumber(row.current_bid) then notify(src,'Gebot zu niedrig oder Auktion beendet.','error') return end
  if not debit(src,bid,'Versteigerung Gebot #'..row.id) then notify(src,'Nicht genug Guthaben.','error') return end
  if row.highest_bidder then local prev=MySQL.single.await('SELECT citizenid FROM rp_characters WHERE citizenid=?',{row.highest_bidder}); if prev then MySQL.update.await('UPDATE rp_accounts SET balance=balance+? WHERE citizenid=?',{row.current_bid,row.highest_bidder}) end end
  MySQL.update.await('UPDATE rp_auctions_plus SET current_bid=?,highest_bidder=? WHERE id=?',{bid,c,row.id})
  MySQL.insert.await('INSERT INTO rp_auction_bids (auction_id,citizenid,amount) VALUES (?,?,?)',{row.id,c,bid}); notify(src,'Hoechstgebot: '..bid..' EUR','success'); return end
 local rows=MySQL.query.await("SELECT * FROM rp_auctions_plus WHERE status='offen' AND ends_at>=NOW() ORDER BY ends_at LIMIT 8") or {}
 notify(src,'Offene Versteigerungen: '..#rows); for _,r in ipairs(rows) do notify(src,('#%d %s: aktuell %s EUR, Ende %s | /versteigerung bieten %d BETRAG'):format(r.id,r.title,r.current_bid,tostring(r.ends_at),r.id)) end
end,false)
