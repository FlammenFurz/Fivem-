-- Eisenach RP KI-Assistent: Antworten aus SQL, optionale KI-API nur serverseitig.
-- Platzhalter: set eisenach_ki_api_key "PLATZHALTER" in server.cfg (nie im Client, keine Secrets im Repo).
-- Direkter Live-Zugriff erst, wenn der Server laeuft und Daniel Zugang/API bereitstellt.
lib.callback.register('ki_assistent:ask', function(src, topic)
    local row = MySQL.single.await('SELECT title, body FROM rp_texts WHERE text_key = ?', { 'ki_' .. tostring(topic or 'hilfe') })
    if row then return row end
    return { title = 'Eisenach KI', body = 'Support: /report, Stadtinfo: /stadt, Leitstelle: 110/112 im Handy (Taste I), Menue: F1.' }
end)
-- Server-Status-API/Webhook + Discord-Bot: vorbereitet, Webhook nur serverseitig per Convar.
-- set eisenach_status_webhook "PLATZHALTER"
