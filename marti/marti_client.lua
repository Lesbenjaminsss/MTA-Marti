-- ============================================
-- MTA SA RP - Marti Taksi | iOS Telefon GUI
-- client.lua
-- ============================================

local ekranG, ekranY = guiGetScreenSize()
local aktifSefer = false
local blip = nil
local seferUcret = 0
local seferSure = 0
local yakinBildirimVerildi = false
local seferMesafeTimer = nil

local DURAKLAR = {
    {x=1969.0,  y=-1704.0, z=13.0, isim="LS Merkez Durak"},
    {x=492.0,   y=-1499.0, z=14.0, isim="Playa del Seville"},
    {x=-92.0,   y=1087.0,  z=19.0, isim="San Fierro Kalmar"},
    {x=1627.0,  y=1808.0,  z=10.0, isim="Las Venturas Strip"},
    {x=2430.0,  y=-1651.0, z=13.0, isim="LS Havalimani"},
    {x=-1916.0, y=274.0,   z=34.0, isim="SF Liman"},
    {x=1233.0,  y=-1332.0, z=13.0, isim="Vinewood"},
    {x=2636.0,  y=1128.0,  z=11.0, isim="LV Colu"},
}

-- =====================
-- STATE
-- =====================
local telefonAcik  = false
local aktifSayfa   = "kilitli"
local telefonAlpha = 0
local musteriBilgi = nil
local geriSayim    = 15
local bildirimler  = {}
local kayitliButonlar = {}
local hoveredBtn   = nil

-- Telefon boyutlari (iPhone orani)
local TW = 250
local TH = 490
local TX = 0
local TY = 0
local RADIUS = 36  -- kose yuvarlama

-- swipe animasyonu icin
local swipeY     = 0
local swipeHedef = 0
local kilitAcik  = false

-- =====================
-- YARDIMCILAR
-- =====================
local function lerp(a, b, t)
    return a + (b - a) * t
end

local function inRect(x, y, rx, ry, rw, rh)
    return x >= rx and x <= rx+rw and y >= ry and y <= ry+rh
end

local function tc(r,g,b,a)
    return tocolor(r,g,b,a or 255)
end

local function drawRect(x,y,w,h,r,g,b,a)
    dxDrawRectangle(x,y,w,h,tc(r,g,b,a))
end

local function drawTxt(txt,x,y,w,h,r,g,b,a,sc,fn,ax,ay)
    dxDrawText(txt,x,y,x+w,y+h,tc(r,g,b,a or 255),
        sc or 1.0, fn or "default",
        ax or "left", ay or "top")
end

-- Cizgi (ince separator)
local function drawLine(x,y,w,r,g,b,a)
    drawRect(x,y,w,1,r,g,b,a or 60)
end

-- =====================
-- BUTON SISTEMI
-- =====================
local function butonTemizle()
    kayitliButonlar = {}
end

local function butonKaydet(id, x, y, w, h)
    kayitliButonlar[id] = {x=x,y=y,w=w,h=h,sayfa=aktifSayfa}
end

-- iOS stilinde buton
local function iosButon(id, x, y, w, h, label, r, g, b, subLabel)
    local isHov = (hoveredBtn == id)
    local bgA   = isHov and 220 or 180

    -- Blur benzeri arka plan
    drawRect(x, y, w, h, r, g, b, bgA)
    -- Ust parlak
    drawRect(x, y, w, 1, 255,255,255, isHov and 80 or 50)
    -- Yazi
    drawTxt(label, x, y, w, h, 255,255,255,255, 0.92,"default-bold","center","center")

    if subLabel then
        drawTxt(subLabel, x, y+h-18, w, 18, 255,255,255,140, 0.68,"default","center")
    end

    butonKaydet(id, x, y, w, h)
end

-- iOS App ikonu
local function appIcon(id, x, y, size, bgR, bgG, bgB, labelBig, labelSmall)
    local isHov = (hoveredBtn == id)
    local s = isHov and size+4 or size
    local ox = isHov and -2 or 0
    local oy = isHov and -2 or 0

    -- Golge
    drawRect(x+ox+3, y+oy+3, s, s, 0,0,0, 60)
    -- Icon arka plan (gradient simule - iki katman)
    drawRect(x+ox, y+oy, s, s, bgR, bgG, bgB, 240)
    drawRect(x+ox, y+oy, s, s/2, 255,255,255, 20)  -- ust parlak
    -- Ikon buyuk harf
    drawTxt(labelBig, x+ox, y+oy, s, s-14, 255,255,255,255, 1.2,"default-bold","center","center")
    -- Alt kucuk yazi (icon altinda)
    drawTxt(labelSmall, x-10, y+s+5, s+20, 16, 255,255,255,200, 0.72,"default","center")

    butonKaydet(id, x+ox-4, y+oy-4, s+8, s+8+18)
end

-- =====================
-- TELEFON GOVDE (iOS Dynamic Island)
-- =====================
local function govdeCiz(a)
    local fa = math.floor

    -- Dis cerceve - koyu metal
    drawRect(TX-12, TY-12, TW+24, TH+24, 28,28,32, fa(255*a))
    -- Ic cerceve
    drawRect(TX-6,  TY-6,  TW+12, TH+12, 38,38,42, fa(255*a))
    -- Ekran
    drawRect(TX, TY, TW, TH, 0,0,0, fa(255*a))

    -- Dynamic Island (ust ortada pill sekli)
    drawRect(TX + TW/2 - 36, TY+8, 72, 18, 0,0,0, fa(255*a))
    drawRect(TX + TW/2 - 32, TY+9, 64, 16, 15,15,15, fa(255*a))
    -- Kamera nokta
    drawRect(TX + TW/2 + 16, TY+12, 7, 7, 30,30,35, fa(255*a))
    drawRect(TX + TW/2 + 18, TY+14, 3, 3, 50,50,60, fa(255*a))

    -- Sag dugmeler
    drawRect(TX+TW+6,  TY+80,  4, 28, 45,45,50, fa(255*a))
    drawRect(TX+TW+6,  TY+120, 4, 22, 45,45,50, fa(255*a))
    -- Sol ses dugmesi
    drawRect(TX-10,    TY+80,  4, 20, 45,45,50, fa(255*a))
    drawRect(TX-10,    TY+108, 4, 32, 45,45,50, fa(255*a))
    drawRect(TX-10,    TY+148, 4, 32, 45,45,50, fa(255*a))

    -- Alt home indicator
    drawRect(TX + TW/2 - 50, TY+TH-10, 100, 4, 60,60,70, fa(180*a))
end

-- =====================
-- STATUS BAR (iOS)
-- =====================
local function statusBar(a)
    local saat = os.date("%H:%M")
    -- Sol: saat
    drawTxt(saat, TX+16, TY+5, 60, 18, 255,255,255,math.floor(255*a), 0.82,"default-bold")
    -- Sag: pil + sinyal
    drawTxt("100%", TX+TW-70, TY+5, 64, 18, 255,255,255,math.floor(200*a), 0.72,"default","right")
    -- Pil ikonu
    drawRect(TX+TW-18, TY+8, 12, 9, 255,255,255,math.floor(80*a))
    drawRect(TX+TW-17, TY+9, 10, 7, 80,200,80,math.floor(math.floor(255*a)))
    drawRect(TX+TW-6,  TY+10, 2, 5, 255,255,255,math.floor(60*a))
end

-- =====================
-- KİLİT EKRANI (iOS)
-- =====================
local function kilitEkraniCiz(a)
    local fa = math.floor

    -- iOS wallpaper gradyani (koyu mavi-mor)
    drawRect(TX, TY, TW, TH, 15,20,45, fa(255*a))
    -- Ust renk
    drawRect(TX, TY, TW, TH*0.4, 25,15,60, fa(80*a))
    -- Alt renk
    drawRect(TX, TY+TH*0.6, TW, TH*0.4, 5,30,60, fa(80*a))

    -- Parlak nokta efekti (ust sol)
    drawRect(TX, TY, 120, 120, 80,40,120, fa(30*a))
    drawRect(TX+TW-100, TY+TH-150, 100, 100, 20,60,100, fa(30*a))

    -- Status bar
    statusBar(a)

    -- Saat (cok buyuk - iOS kilit stili)
    local saatB = os.date("%H:%M")
    dxDrawText(saatB,
        TX, TY+60, TX+TW, TY+140,
        tc(255,255,255,fa(255*a)),
        3.2, "default-bold", "center", "center")

    -- Tarih
    local gunler = {"Pazar","Pazartesi","Sali","Carsamba","Persembe","Cuma","Cumartesi"}
    local aylar  = {"Ocak","Subat","Mart","Nisan","Mayis","Haziran",
                    "Temmuz","Agustos","Eylul","Ekim","Kasim","Aralik"}
    local simdi  = os.time()
    local gun    = gunler[tonumber(os.date("%w",simdi))+1] or ""
    local ay     = aylar[tonumber(os.date("%m",simdi))] or ""
    local tarih  = gun .. ", " .. os.date("%d") .. " " .. ay
    drawTxt(tarih, TX, TY+148, TW, 24,
        255,255,255,fa(200*a), 0.88,"default","center")

    -- Bildirim karti (Marti app bildirimi gibi)
    drawRect(TX+20, TY+190, TW-40, 70, 255,255,255, fa(20*a))
    drawRect(TX+20, TY+190, TW-40, 70, 40,50,80, fa(180*a))
    -- Sol ust kose renk
    drawRect(TX+20, TY+190, 4, 70, 255,200,0, fa(255*a))
    drawTxt("Marti Taksi", TX+32, TY+198, TW-60, 18,
        255,200,0,fa(220*a), 0.78,"default-bold")
    drawTxt("Gorev icin kilidi acin ve uygulamayi", TX+32, TY+216, TW-52, 16,
        220,220,240,fa(180*a), 0.7,"default")
    drawTxt("acin. Bekleyen musteriler var!", TX+32, TY+230, TW-52, 16,
        220,220,240,fa(180*a), 0.7,"default")
    drawTxt("simdi", TX+TW-60, TY+198, 40, 18,
        160,160,200,fa(160*a), 0.68,"default","right")

    -- Kaydirma cizgisi - swipe indicator
    local swipeOfs = math.abs(math.sin(getTickCount()/800)) * 8
    drawRect(TX+TW/2-40, TY+TH-85+swipeOfs, 80, 3, 255,255,255, fa(100*a))

    -- Kilit ac butonu (iOS tarzı pill)
    local btnY = TY + TH - 72 + swipeOfs
    drawRect(TX+30, btnY, TW-60, 44, 255,255,255, fa(25*a))
    drawRect(TX+30, btnY, TW-60, 44, 80,90,140, fa(160*a))
    drawRect(TX+30, btnY, TW-60, 1,  255,255,255,fa(80*a))

    dxDrawText("Kilidi Ac",
        TX+30, btnY, TX+TW-30, btnY+44,
        tc(255,255,255,fa(255*a)),
        0.95,"default-bold","center","center")

    butonKaydet("kilidiAc", TX+30, btnY, TW-60, 44)

    drawTxt("[ F6 ] Kapat", TX, TY+TH-18, TW, 16,
        255,255,255,fa(80*a), 0.65,"default","center")
end

-- =====================
-- ANA EKRAN (iOS Home Screen)
-- =====================
local function anaEkranCiz(a)
    local fa = math.floor
    local aktif = getElementData(localPlayer, "marti:aktif")

    -- iOS wallpaper (koyu)
    drawRect(TX, TY, TW, TH, 12,14,24, fa(255*a))
    drawRect(TX, TY, TW, 180, 18,22,50, fa(60*a))

    -- Status bar
    statusBar(a)

    -- Baslik widget
    drawTxt("Marti Taksi", TX+16, TY+32, TW, 24,
        255,255,255,fa(255*a), 1.0,"default-bold")
    -- Durum badge
    if aktif then
        drawRect(TX+TW-88, TY+34, 72, 20, 30,100,50, fa(220*a))
        drawRect(TX+TW-88, TY+34, 72, 20, 0,0,0, fa(0))
        drawTxt("Aktif", TX+TW-88, TY+34, 72, 20,
            60,220,120,fa(255*a), 0.75,"default-bold","center","center")
    else
        drawRect(TX+TW-80, TY+34, 64, 20, 80,20,20, fa(220*a))
        drawTxt("Pasif", TX+TW-80, TY+34, 64, 20,
            255,100,100,fa(255*a), 0.75,"default-bold","center","center")
    end

    -- Widget bar (hava durumu gibi ufak bilgi)
    drawRect(TX+16, TY+58, TW-32, 34, 255,255,255, fa(12*a))
    drawRect(TX+16, TY+58, TW-32, 34, 30,40,80, fa(160*a))
    drawRect(TX+16, TY+58, TW-32, 1, 255,255,255, fa(50*a))
    local sefer  = getElementData(localPlayer, "marti:sefer") or 0
    local kazanc = getElementData(localPlayer, "marti:kazanc") or 0
    local para   = getElementData(localPlayer, "rp:para") or 0
    drawTxt(sefer.." sefer", TX+24, TY+58, 80, 34,
        200,200,255,fa(220*a), 0.78,"default","left","center")
    drawLine(TX+TW/2, TY+62, 1, 255,255,255,30)
    drawTxt("$"..para.." bakiye", TX+TW/2+6, TY+58, 100, 34,
        200,200,255,fa(220*a), 0.78,"default","left","center")
    if aktifSefer then
        local dk = math.floor(seferSure/60)
        local sn = math.floor(seferSure%60)
        drawTxt(string.format("%02d:%02d", dk, sn), TX+TW-60, TY+58, 44, 34,
            60,220,120,fa(255*a), 0.82,"default-bold","right","center")
    end

    -- APP GRIDI (iOS 2x2)
    local ikonBoy = 58
    local padX    = 26
    local padY    = TY + 105
    local gap     = (TW - padX*2 - ikonBoy*2) / 1  -- iki ikon arasindaki bosluk

    -- Satir 1
    appIcon("goreve", TX+padX,          padY,      ikonBoy,
        aktif and 60 or 60, aktif and 120 or 80, aktif and 30 or 180,
        "GO", aktif and "Aktif" or "Basla")

    appIcon("musteri", TX+padX+ikonBoy+gap, padY,  ikonBoy,
        20,100,180,
        "TEL", "Musteri")

    -- Satir 2
    appIcon("stats",  TX+padX,          padY+ikonBoy+30, ikonBoy,
        90,40,160,
        "ST", "Istatistik")

    appIcon("birak",  TX+padX+ikonBoy+gap, padY+ikonBoy+30, ikonBoy,
        160,30,30,
        "X", "Birak")

    -- Aktif sefer karti (iOS notification card)
    if aktifSefer then
        local cY = TY+268
        drawRect(TX+16, cY, TW-32, 68, 255,255,255, fa(14*a))
        drawRect(TX+16, cY, TW-32, 68, 20,60,30, fa(200*a))
        drawRect(TX+16, cY, TW-32, 1,  60,220,120, fa(220*a))
        drawRect(TX+16, cY, 3, 68, 60,220,120, fa(255*a))
        drawTxt("Aktif Sefer", TX+26, cY+8, TW-52, 18,
            60,220,120,fa(255*a), 0.82,"default-bold")
        local dk = math.floor(seferSure/60)
        local sn = math.floor(seferSure%60)
        drawTxt(string.format("$%d  |  %02d:%02d sure", seferUcret, dk, sn),
            TX+26, cY+27, TW-52, 18, 255,255,255,fa(220*a), 0.82,"default")
        -- Tamamla butonu (kucuk)
        drawRect(TX+16+TW-32-70, cY+40, 62, 22, 60,220,120, fa(200*a))
        drawTxt("Tamamla", TX+16+TW-32-70, cY+40, 62, 22,
            255,255,255,fa(255*a), 0.72,"default-bold","center","center")
        butonKaydet("tamamla", TX+16+TW-32-70, cY+40, 62, 22)
    end

    -- Alt Dock (iOS tarzı)
    drawRect(TX, TY+TH-62, TW, 62, 255,255,255, fa(10*a))
    drawRect(TX, TY+TH-62, TW, 62, 15,18,35, fa(200*a))
    drawRect(TX, TY+TH-62, TW, 1,  255,255,255, fa(40*a))

    -- Dock ikonlari
    local dockY = TY+TH-52
    local d1x   = TX + TW/2 - 50
    -- Geri (kilit)
    drawRect(d1x-2, dockY+2, 28, 28, 255,255,255, fa(15*a))
    drawRect(d1x-2, dockY+2, 28, 28, 40,50,100, fa(160*a))
    drawTxt("<<", d1x-2, dockY+2, 28, 28, 200,200,255,fa(220*a), 0.78,"default-bold","center","center")
    butonKaydet("geri_kilit", d1x-2, dockY+2, 28, 28)

    -- Home indicator
    drawRect(TX+TW/2-35, TY+TH-8, 70, 3, 255,255,255, fa(120*a))
end

-- =====================
-- MUSTERI EKRANI (iOS incoming call)
-- =====================
local function musteriEkraniCiz(a)
    if not musteriBilgi then return end
    local fa = math.floor
    local h  = musteriBilgi.hedef

    -- Koyu arka plan
    drawRect(TX, TY, TW, TH, 10,12,22, fa(255*a))
    -- Ust blur efekti
    drawRect(TX, TY, TW, TH/2, 20,30,10, fa(math.floor(math.abs(math.sin(getTickCount()/500))*30*a)))

    statusBar(a)

    -- Arayan bilgisi (iOS incoming call gibi)
    drawTxt("Gelen Cagri", TX, TY+30, TW, 22,
        200,200,200,fa(180*a), 0.8,"default","center")

    -- Profil dairesi (sarı Marti logosu)
    local cx = TX + TW/2
    local cy = TY + 110
    drawRect(cx-45, cy-45, 90, 90, 255,200,0, fa(30*a))
    drawRect(cx-40, cy-40, 80, 80, 30,30,50, fa(255*a))
    drawRect(cx-40, cy-40, 80, 80, 255,200,0, fa(15*a))
    dxDrawText("M",
        cx-40, cy-40, cx+40, cy+40,
        tc(255,200,0,fa(255*a)),
        2.8,"default-bold","center","center")

    drawTxt("Marti Taksi",    TX, cy+50, TW, 24, 255,255,255,fa(255*a), 1.0,"default-bold","center")
    drawTxt("Yeni Yolcu Beklıyor", TX, cy+74, TW, 20, 180,180,200,fa(200*a), 0.78,"default","center")

    -- Geri sayim
    local gRr,gRg,gRb = 60,220,120
    if geriSayim <= 8 then gRr,gRg,gRb = 255,180,0 end
    if geriSayim <= 4 then gRr,gRg,gRb = 255,70,70 end
    drawTxt(geriSayim.." sn", TX, cy+96, TW, 20,
        gRr,gRg,gRb,fa(220*a), 0.82,"default-bold","center")

    -- Bilgi kartlari
    local c1Y = TY+268
    -- Hedef
    drawRect(TX+16, c1Y, TW-32, 46, 255,255,255, fa(12*a))
    drawRect(TX+16, c1Y, TW-32, 46, 28,32,60, fa(200*a))
    drawRect(TX+16, c1Y, 3, 46, 255,200,0, fa(255*a))
    drawTxt("Hedef", TX+26, c1Y+5, TW-52, 16, 180,160,0,fa(180*a), 0.72,"default")
    drawTxt(h.isim,  TX+26, c1Y+22, TW-52, 20, 255,255,255,fa(255*a), 0.88,"default-bold")

    -- Ucret
    drawRect(TX+16, c1Y+54, TW-32, 46, 255,255,255, fa(12*a))
    drawRect(TX+16, c1Y+54, TW-32, 46, 20,50,28, fa(200*a))
    drawRect(TX+16, c1Y+54, 3, 46, 60,220,120, fa(255*a))
    drawTxt("Ucret", TX+26, c1Y+59, TW-52, 16, 40,160,80,fa(180*a), 0.72,"default")
    drawTxt("$"..musteriBilgi.ucret, TX+26, c1Y+76, TW-52, 20, 60,220,120,fa(255*a), 0.88,"default-bold")

    -- iOS call butonlari (yesil telefon / kirmizi kapat)
    local btnY = TY + TH - 90
    local btnR = 30  -- yaricap simulasyonu

    -- REDDET (sol - kirmizi)
    drawRect(TX+28,       btnY, 72, 72, 200,40,40,  fa(240*a))
    drawRect(TX+28,       btnY, 72, 2,  255,100,100,fa(120*a))
    if hoveredBtn == "reddet" then
        drawRect(TX+28, btnY, 72, 72, 255,255,255, fa(20*a))
    end
    dxDrawText("X",
        TX+28, btnY, TX+100, btnY+72,
        tc(255,255,255,fa(255*a)), 2.2,"default-bold","center","center")
    drawTxt("Reddet", TX+14, btnY+76, 100, 16,
        200,120,120,fa(180*a), 0.7,"default","center")
    butonKaydet("reddet", TX+28, btnY, 72, 72)

    -- KABUL (sag - yesil)
    local kx = TX+TW-100
    drawRect(kx,          btnY, 72, 72, 30,160,60,  fa(240*a))
    drawRect(kx,          btnY, 72, 2,  80,255,120, fa(120*a))
    if hoveredBtn == "kabul" then
        drawRect(kx, btnY, 72, 72, 255,255,255, fa(20*a))
    end
    dxDrawText("OK",
        kx, btnY, kx+72, btnY+72,
        tc(255,255,255,fa(255*a)), 1.6,"default-bold","center","center")
    drawTxt("Kabul", kx, btnY+76, 72, 16,
        120,200,140,fa(180*a), 0.7,"default","center")
    butonKaydet("kabul", kx, btnY, 72, 72)

    -- Home indicator
    drawRect(TX+TW/2-35, TY+TH-8, 70, 3, 255,255,255, fa(120*a))
end

-- =====================
-- STATS EKRANI
-- =====================
local function statsEkraniCiz(a)
    local fa = math.floor

    drawRect(TX, TY, TW, TH, 10,12,22, fa(255*a))
    statusBar(a)

    -- Baslik
    drawTxt("Istatistik", TX+16, TY+30, TW-80, 28,
        255,255,255,fa(255*a), 1.1,"default-bold")
    -- Geri butonu (iOS sol ok)
    drawRect(TX+TW-70, TY+32, 58, 24, 255,255,255, fa(15*a))
    drawRect(TX+TW-70, TY+32, 58, 24, 40,50,100, fa(160*a))
    drawTxt("< Geri", TX+TW-70, TY+32, 58, 24,
        150,170,255,fa(240*a), 0.75,"default-bold","center","center")
    butonKaydet("stats_geri", TX+TW-70, TY+32, 58, 24)

    -- Ozet widget
    drawRect(TX+16, TY+65, TW-32, 50, 255,255,255, fa(12*a))
    drawRect(TX+16, TY+65, TW-32, 50, 25,30,60, fa(200*a))
    drawRect(TX+16, TY+65, TW-32, 1,  255,255,255, fa(50*a))

    local sefer  = getElementData(localPlayer, "marti:sefer") or 0
    local kazanc = getElementData(localPlayer, "marti:kazanc") or 0
    local para   = getElementData(localPlayer, "rp:para") or 0
    local ort    = sefer > 0 and math.floor(kazanc/sefer) or 0

    drawTxt(sefer.." Sefer", TX+24, TY+65, TW/2-32, 50,
        255,255,255,fa(255*a), 0.95,"default-bold","left","center")
    drawLine(TX+TW/2, TY+72, 1, 255,255,255, 40)
    drawTxt("$"..para, TX+TW/2+8, TY+65, TW/2-32, 50,
        60,220,120,fa(255*a), 0.95,"default-bold","left","center")

    -- Kartlar
    local function statKart(y, baslik, deger, br, bg, bb, alt)
        drawRect(TX+16, y, TW-32, 68, 255,255,255, fa(10*a))
        drawRect(TX+16, y, TW-32, 68, 18,22,45,    fa(210*a))
        drawRect(TX+16, y, TW-32, 1,  255,255,255, fa(40*a))
        drawRect(TX+16, y, 3, 68, br,bg,bb, fa(255*a))
        drawTxt(baslik, TX+26, y+8, TW-50, 18, br,bg,bb, fa(180*a), 0.72,"default")
        dxDrawText(tostring(deger),
            TX+26, y+26, TX+TW-20, y+65,
            tc(255,255,255,fa(255*a)), 2.0,"default-bold","left","top")
        if alt then
            drawTxt(alt, TX+26, y+52, TW-50, 16, 120,120,160,fa(160*a), 0.7,"default")
        end
    end

    statKart(TY+128,  "TOPLAM SEFER",      sefer,        160,100,255, "sefer tamamlandi")
    statKart(TY+208,  "MARTI KAZANCI",     "$"..kazanc,  255,200,0,   "martiden kazanilan toplam")
    statKart(TY+288,  "CUZDANINDAKI PARA", "$"..para,    60,220,120,  "mevcut bakiyen")
    statKart(TY+368,  "ORTALAMA UCRET",    "$"..ort,     80,180,255,  "sefer basi ortalama")

    local isAktif = getElementData(localPlayer, "marti:aktif")
    drawRect(TX+16, TY+448, TW-32, 34, 255,255,255, fa(10*a))
    drawRect(TX+16, TY+448, TW-32, 34, 18,22,45, fa(210*a))
    drawRect(TX+16, TY+448, TW-32, 1, 255,255,255, fa(40*a))
    if isAktif then
        drawRect(TX+16, TY+448, 3, 34, 60,220,120, fa(255*a))
        drawTxt("Aktif Sofor - Gorevde", TX+26, TY+448, TW-50, 34,
            60,220,120,fa(255*a), 0.82,"default-bold","left","center")
    else
        drawRect(TX+16, TY+448, 3, 34, 255,70,70, fa(255*a))
        drawTxt("Gorev Disi", TX+26, TY+448, TW-50, 34,
            255,70,70,fa(255*a), 0.82,"default-bold","left","center")
    end

    drawRect(TX+TW/2-35, TY+TH-8, 70, 3, 255,255,255, fa(120*a))
end

-- =====================
-- ANA RENDER
-- =====================
addEventHandler("onClientRender", root, function()
    -- Alpha animasyon
    if telefonAcik then
        if telefonAlpha < 255 then telefonAlpha = math.min(telefonAlpha + 18, 255) end
    else
        if telefonAlpha > 0   then telefonAlpha = math.max(telefonAlpha - 18, 0)   end
    end

    TX = math.floor((ekranG - TW) / 2)
    TY = math.floor((ekranY - TH) / 2)

    if telefonAlpha > 2 then
        local a = telefonAlpha / 255
        butonTemizle()
        govdeCiz(a)
        if     aktifSayfa == "kilitli" then kilitEkraniCiz(a)
        elseif aktifSayfa == "ana"     then anaEkranCiz(a)
        elseif aktifSayfa == "musteri" then musteriEkraniCiz(a)
        elseif aktifSayfa == "stats"   then statsEkraniCiz(a)
        end
    end

    if aktifSefer then seferSure = seferSure + 0.016 end

    -- Bildirimler
    local by = 70
    for i = #bildirimler, 1, -1 do
        local b = bildirimler[i]
        local g = getTickCount() - b.zaman
        local ba = g > 3500 and math.max(0, 255-math.floor(((g-3500)/700)*255)) or 255
        if g > 4200 then
            table.remove(bildirimler, i)
        else
            drawRect(ekranG-314, by, 304, 38, 10,12,20, math.floor(ba*0.92))
            drawRect(ekranG-314, by, 4,   38, b.r,b.g,b.b, ba)
            dxDrawText(b.mesaj, ekranG-306, by+4, ekranG-10, by+34,
                tc(255,255,255,ba), 0.84,"default-bold")
            by = by + 45
        end
    end

    -- Mini HUD
    if aktifSefer and not telefonAcik then
        local hw = 300
        local hx = math.floor((ekranG-hw)/2)
        local hy = ekranY - 82
        drawRect(hx, hy, hw, 66, 8,10,20, 210)
        drawRect(hx, hy, hw, 2,  255,200,0, 255)
        drawRect(hx, hy, 2,  66, 255,200,0, 255)
        drawTxt("MARTI - AKTIF SEFER", hx+10, hy+6, hw-20, 20, 255,200,0,255, 0.85,"default-bold")
        drawTxt("$"..seferUcret, hx+10, hy+28, hw/2, 22, 60,220,120,255, 1.05,"default-bold")
        local dk = math.floor(seferSure/60)
        local sn = math.floor(seferSure%60)
        drawTxt(string.format("%02d:%02d",dk,sn), hx+hw/2, hy+28, hw/2-10, 22,
            255,255,255,255, 1.05,"default","right")
        drawTxt("[ F6 ] Telefon", hx, hy+50, hw, 14, 80,80,100,200, 0.68,"default","center")
    end

    -- Hover guncelle
    if telefonAcik and telefonAlpha > 100 then
        local cx, cy = getCursorPosition()
        if cx and cy then
            cx = cx * ekranG
            cy = cy * ekranY
            hoveredBtn = nil
            for id, b in pairs(kayitliButonlar) do
                if b.sayfa == aktifSayfa and inRect(cx,cy,b.x,b.y,b.w,b.h) then
                    hoveredBtn = id
                    break
                end
            end
        end
    end
end)

-- =====================
-- TIKLAMA
-- =====================
addEventHandler("onClientClick", root, function(btn, durum, x, y)
    if btn ~= "left" or durum ~= "down" then return end
    if not telefonAcik or telefonAlpha < 140 then return end

    local tiklanan = nil
    for id, b in pairs(kayitliButonlar) do
        if b.sayfa == aktifSayfa and inRect(x,y,b.x,b.y,b.w,b.h) then
            tiklanan = id
            break
        end
    end

    if not tiklanan then return end

    -- Kilit ekrani
    if tiklanan == "kilidiAc" then
        aktifSayfa = "ana"
        butonTemizle()

    -- Ana sayfa
    elseif tiklanan == "goreve" then
        local isAktif = getElementData(localPlayer, "marti:aktif")
        if isAktif then
            triggerEvent("marti:bildirim", localPlayer, "info", "Zaten aktif soforsin!")
        else
            triggerServerEvent("marti:meslekAl", localPlayer)
        end

    elseif tiklanan == "musteri" then
        if not getElementData(localPlayer, "marti:aktif") then
            triggerEvent("marti:bildirim", localPlayer, "error", "Once goreve basla!")
            return
        end
        if aktifSefer then
            triggerEvent("marti:bildirim", localPlayer, "error", "Once mevcut seferi bitir!")
            return
        end
        local hedef = DURAKLAR[math.random(1,#DURAKLAR)]
        local ucret = math.random(80, 350)
        musteriBilgi = {hedef=hedef, ucret=ucret, timer=nil}
        geriSayim = 15
        aktifSayfa = "musteri"
        butonTemizle()

        musteriBilgi.timer = setTimer(function()
            geriSayim = geriSayim - 1
            if geriSayim <= 0 then
                if musteriBilgi and musteriBilgi.timer then
                    killTimer(musteriBilgi.timer)
                end
                musteriBilgi = nil
                aktifSayfa = "ana"
                butonTemizle()
                triggerEvent("marti:bildirim", localPlayer, "warn", "Sure doldu, musteri gitti!")
            end
        end, 1000, 15)

    elseif tiklanan == "stats" then
        aktifSayfa = "stats"
        butonTemizle()

    elseif tiklanan == "birak" then
        triggerServerEvent("marti:meslekBirak", localPlayer)

    elseif tiklanan == "tamamla" then
        triggerServerEvent("marti:seferTamamla", localPlayer)

    elseif tiklanan == "geri_kilit" then
        aktifSayfa = "kilitli"
        butonTemizle()

    -- Musteri sayfasi
    elseif tiklanan == "kabul" then
        if musteriBilgi then
            if musteriBilgi.timer then killTimer(musteriBilgi.timer) end
            local h = musteriBilgi.hedef
            musteriBilgi = nil
            aktifSayfa = "ana"
            butonTemizle()
            triggerServerEvent("marti:seferBaslat", localPlayer, h.x, h.y, h.z, h.isim)
        end

    elseif tiklanan == "reddet" then
        if musteriBilgi then
            if musteriBilgi.timer then killTimer(musteriBilgi.timer) end
            musteriBilgi = nil
            aktifSayfa = "ana"
            butonTemizle()
            triggerEvent("marti:bildirim", localPlayer, "warn", "Musteri reddedildi.")
        end

    -- Stats sayfasi
    elseif tiklanan == "stats_geri" then
        aktifSayfa = "ana"
        butonTemizle()
    end
end)

-- =====================
-- SERVER EVENTLER
-- =====================
addEvent("marti:seferBilgi", true)
addEventHandler("marti:seferBilgi", localPlayer, function(hx,hy,hz,hIsim,ucret)
    aktifSefer  = true
    seferUcret  = ucret
    seferSure   = 0
    yakinBildirimVerildi = false

    if blip then destroyElement(blip) end
    blip = createBlip(hx, hy, hz, 56, 2, 255, 200, 0, 255)
    setWaypointPosition(hx, hy, hz)

    if seferMesafeTimer then killTimer(seferMesafeTimer) end
    seferMesafeTimer = setTimer(function()
        if not aktifSefer then killTimer(seferMesafeTimer) return end
        local px,py,pz = getElementPosition(localPlayer)
        local mesafe = getDistanceBetweenPoints3D(px,py,pz,hx,hy,hz)
        if mesafe <= 30 and not yakinBildirimVerildi then
            yakinBildirimVerildi = true
            triggerEvent("marti:bildirim", localPlayer, "success",
                "Hedefe ulastın! Telefondan tamamla butonuna bas.")
        end
    end, 1000, 0)
end)

addEvent("marti:seferBitti", true)
addEventHandler("marti:seferBitti", localPlayer, function(ucret, toplamSefer, toplamKazanc)
    aktifSefer  = false
    seferSure   = 0
    yakinBildirimVerildi = false
    if seferMesafeTimer then killTimer(seferMesafeTimer) seferMesafeTimer = nil end
    if blip and isElement(blip) then destroyElement(blip) blip = nil end
    triggerEvent("marti:bildirim", localPlayer, "success",
        string.format("+$%d kazandin! (%d. sefer)", ucret, toplamSefer))
end)

addEvent("marti:bildirim", true)
addEventHandler("marti:bildirim", localPlayer, function(tip, mesaj)
    local r,g,b = 80,180,255
    if tip=="success" then r,g,b=60,220,120
    elseif tip=="error" then r,g,b=255,70,70
    elseif tip=="warn"  then r,g,b=255,180,0
    end
    table.insert(bildirimler, 1, {mesaj=mesaj,r=r,g=g,b=b,zaman=getTickCount()})
    if #bildirimler > 4 then table.remove(bildirimler) end
end)

-- F6 ile ac/kapat
bindKey("F6", "down", function()
    telefonAcik = not telefonAcik
    showCursor(telefonAcik)
    if telefonAcik then
        aktifSayfa = "kilitli"
        butonTemizle()
    end
end)

addCommandHandler("tel", function()
    telefonAcik = not telefonAcik
    showCursor(telefonAcik)
    if telefonAcik then
        aktifSayfa = "kilitli"
        butonTemizle()
    end
end)

addCommandHandler("tamamla", function()
    if not aktifSefer then
        triggerEvent("marti:bildirim", localPlayer, "error", "Aktif sefer yok!")
        return
    end
    triggerServerEvent("marti:seferTamamla", localPlayer)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    outputChatBox("==============================", 255, 200, 0)
    outputChatBox("  MARTI TAKSI yuklendi!", 255, 200, 0)
    outputChatBox("  [ F6 ] Telefonu ac/kapat", 255, 255, 255)
    outputChatBox("==============================", 255, 200, 0)
end)
