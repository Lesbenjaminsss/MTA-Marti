-- ============================================
-- MTA SA RP - Martı Taksi Sistemi
-- server.lua
-- ============================================

local MARTI_RENK = {255, 200, 0} -- Sarı
local MARTI_TAG = "[MARTİ]"

local aktifSoforler = {} -- oyuncu -> {arac, yolcu, ucret, baslangic}

-- =====================
-- MESLEK AL
-- =====================
addEvent("marti:meslekAl", true)
addEventHandler("marti:meslekAl", root, function()
    local oyuncu = source or client

    if getElementData(oyuncu, "marti:aktif") then
        triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "error", "Zaten Martı şoförüsün!")
        return
    end

    setElementData(oyuncu, "marti:aktif", true)
    setElementData(oyuncu, "marti:kazanc", 0)
    setElementData(oyuncu, "marti:sefer", 0)

    -- Tag ekle
    local isim = getPlayerName(oyuncu)
    if not isim:find("%[MARTİ%]") then
        setPlayerName(oyuncu, MARTI_TAG .. " " .. isim)
    end

    -- Üniforma skin
    setElementModel(oyuncu, 55) -- Taksi şoförü skin

    triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "success", "Martı şoförü oldun! /taksi ile müşteri ara.")
    outputChatBox(MARTI_TAG .. " " .. getPlayerName(oyuncu) .. " göreve başladı!", root, MARTI_RENK[1], MARTI_RENK[2], MARTI_RENK[3])
end)

-- =====================
-- MESLEK BIRAK
-- =====================
addEvent("marti:meslekBirak", true)
addEventHandler("marti:meslekBirak", root, function()
    local oyuncu = source or client

    if not getElementData(oyuncu, "marti:aktif") then
        triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "error", "Martı şoförü değilsin!")
        return
    end

    -- Aktif sefer varsa iptal et
    if aktifSoforler[oyuncu] then
        local veri = aktifSoforler[oyuncu]
        if veri.yolcu and isElement(veri.yolcu) then
            triggerClientEvent(veri.yolcu, "marti:bildirim", veri.yolcu, "error", "Şoför görevi bıraktı, sefer iptal!")
            removeVehiclePassenger(veri.yolcu)
        end
        aktifSoforler[oyuncu] = nil
    end

    local kazanc = getElementData(oyuncu, "marti:kazanc") or 0
    local sefer = getElementData(oyuncu, "marti:sefer") or 0

    -- Tag kaldır
    local isim = getPlayerName(oyuncu):gsub("%[MARTİ%] ", "")
    setPlayerName(oyuncu, isim)

    setElementData(oyuncu, "marti:aktif", false)
    setElementData(oyuncu, "marti:kazanc", 0)
    setElementData(oyuncu, "marti:sefer", 0)
    setElementModel(oyuncu, 0)

    triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "info",
        string.format("Görev bitti! %d sefer, $%d kazandın.", sefer, kazanc))
end)

-- =====================
-- SEFER BAŞLAT
-- =====================
addEvent("marti:seferBaslat", true)
addEventHandler("marti:seferBaslat", root, function(hedefX, hedefY, hedefZ, hedefIsim)
    local oyuncu = source

    if not getElementData(oyuncu, "marti:aktif") then return end
    if aktifSoforler[oyuncu] then
        triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "error", "Zaten aktif bir seferin var!")
        return
    end

    -- Taksi araç kontrolü
    local arac = getPedOccupiedVehicle(oyuncu)
    if not arac then
        triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "error", "Önce taksi aracına bin!")
        return
    end

    local mesafe = math.random(800, 3000)
    local ucret = math.floor(mesafe * 0.15 + math.random(20, 80))

    aktifSoforler[oyuncu] = {
        arac = arac,
        hedefX = hedefX,
        hedefY = hedefY,
        hedefZ = hedefZ,
        hedefIsim = hedefIsim,
        ucret = ucret,
        sure = 0
    }

    triggerClientEvent(oyuncu, "marti:seferBilgi", oyuncu, hedefX, hedefY, hedefZ, hedefIsim, ucret)
    triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "success",
        string.format("Sefer başladı! Hedef: %s | Ücret: $%d", hedefIsim, ucret))
end)

-- =====================
-- SEFER TAMAMLA
-- =====================
local TAMAMLAMA_MESAFE = 30 -- metre cinsinden hedefe max uzaklık

addEvent("marti:seferTamamla", true)
addEventHandler("marti:seferTamamla", root, function()
    local oyuncu = source

    if not aktifSoforler[oyuncu] then
        triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "error", "Aktif sefer yok!")
        return
    end

    local veri = aktifSoforler[oyuncu]

    -- Oyuncunun hedefe olan mesafesini kontrol et
    local px, py, pz = getElementPosition(oyuncu)
    local mesafe = getDistanceBetweenPoints3D(px, py, pz, veri.hedefX, veri.hedefY, veri.hedefZ)

    if mesafe > TAMAMLAMA_MESAFE then
        triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "error",
            string.format("Hedefe çok uzaksın! %.0f metre daha yaklaş.", mesafe - TAMAMLAMA_MESAFE))
        return
    end

    local ucret = veri.ucret

    -- Para ekle
    local mevcutPara = getElementData(oyuncu, "rp:para") or 0
    setElementData(oyuncu, "rp:para", mevcutPara + ucret)

    -- İstatistik güncelle
    local kazanc = (getElementData(oyuncu, "marti:kazanc") or 0) + ucret
    local sefer = (getElementData(oyuncu, "marti:sefer") or 0) + 1
    setElementData(oyuncu, "marti:kazanc", kazanc)
    setElementData(oyuncu, "marti:sefer", sefer)

    aktifSoforler[oyuncu] = nil

    triggerClientEvent(oyuncu, "marti:seferBitti", oyuncu, ucret, sefer, kazanc)
end)

-- =====================
-- KOMUTLAR
-- =====================
addCommandHandler("taksi", function(oyuncu)
    if not getElementData(oyuncu, "marti:aktif") then
        triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "error", "Martı şoförü değilsin! /martiol ile başla.")
        return
    end
    triggerClientEvent(oyuncu, "marti:musteriBul", oyuncu)
end)

addCommandHandler("martiol", function(oyuncu)
    if getElementData(oyuncu, "marti:aktif") then
        triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "error", "Zaten Martı şoförüsün!")
        return
    end
    setElementData(oyuncu, "marti:aktif", true)
    setElementData(oyuncu, "marti:kazanc", 0)
    setElementData(oyuncu, "marti:sefer", 0)
    local isim = getPlayerName(oyuncu)
    if not isim:find("%[MARTİ%]") then
        setPlayerName(oyuncu, MARTI_TAG .. " " .. isim)
    end
    setElementModel(oyuncu, 55)
    triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "success", "Martı şoförü oldun! /taksi ile müşteri ara.")
    outputChatBox(MARTI_TAG .. " " .. getPlayerName(oyuncu) .. " göreve başladı!", root, MARTI_RENK[1], MARTI_RENK[2], MARTI_RENK[3])
end)

addCommandHandler("martibırak", function(oyuncu)
    if not getElementData(oyuncu, "marti:aktif") then
        triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "error", "Martı şoförü değilsin!")
        return
    end
    if aktifSoforler[oyuncu] then
        aktifSoforler[oyuncu] = nil
    end
    local kazanc = getElementData(oyuncu, "marti:kazanc") or 0
    local sefer = getElementData(oyuncu, "marti:sefer") or 0
    local isim = getPlayerName(oyuncu):gsub("%[MARTİ%] ", "")
    setPlayerName(oyuncu, isim)
    setElementData(oyuncu, "marti:aktif", false)
    setElementData(oyuncu, "marti:kazanc", 0)
    setElementData(oyuncu, "marti:sefer", 0)
    setElementModel(oyuncu, 0)
    triggerClientEvent(oyuncu, "marti:bildirim", oyuncu, "info",
        string.format("Görev bitti! %d sefer, $%d kazandın.", sefer, kazanc))
end)

addCommandHandler("martistats", function(oyuncu)
    local kazanc = getElementData(oyuncu, "marti:kazanc") or 0
    local sefer = getElementData(oyuncu, "marti:sefer") or 0
    outputChatBox("━━━━ 🚕 MARTİ İSTATİSTİK ━━━━", oyuncu, 255, 200, 0)
    outputChatBox("  Sefer: " .. sefer, oyuncu, 255, 255, 255)
    outputChatBox("  Kazanç: $" .. kazanc, oyuncu, 100, 255, 100)
    outputChatBox("━━━━━━━━━━━━━━━━━━━━━━━━━━", oyuncu, 255, 200, 0)
end)
