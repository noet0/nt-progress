--[[
    nt-progress - Main Client Script
    Tamamen bağımsız (standalone) progress bar sistemi.

    Hiçbir kaynağa (ox_lib dahil) sabit bağımlılığı yoktur; tek başına çalışır.
    Diğer script/framework'lerle iki farklı yoldan entegre edilebilir:

    1) EXPORT (önerilen, her zaman çalışır):
         exports['nt-progress']:Progress(data)
         exports['nt-progress']:ProgressCircle(data)
         exports['nt-progress']:IsActive()
         exports['nt-progress']:Cancel()

    2) ox_lib UYUMLULUĞU (opsiyonel, dosya yaması gerektirir):
         lib.progressBar/lib.progressCircle çağrılarını yakalamak FiveM
         mimarisi gereği runtime'da "otomatik algılama" ile mümkün değildir
         (ox_lib'i import eden her kaynak kendi bağımsız 'lib' kopyasını
         derler). Bunun yerine ox_lib'in kendi progress.lua dosyasını
         yönlendirecek şekilde yamalayın — bkz. README.md > "ox_lib
         Entegrasyonu" (otomatik yama seçeneği server/main.lua içinde de
         mevcuttur, Config.AutoPatchOxLib ile).

    3) SUNUCUDAN TETİKLEME (opsiyonel, server/main.lua ile):
         Başka bir resource'un SUNUCU tarafı belirli bir oyuncuda progress
         başlatabilir: exports['nt-progress']:Progress(source, data)

    Özellikler:
    - Citizen.Await + promise async yapı (FiveM çekirdek özelliği)
    - Mutex/lock sistemi (aynı anda tek progress)
    - ESC / BACKSPACE / X ile iptal
    - Boolean dönüş (true = tamamlandı, false = iptal)
]]

-------------------------------------------------
-- STATE & LOCALIZATION
-------------------------------------------------

local progressActive = false
local progressPromise = nil
local progressData = nil

local Locales = {}

local function LoadLocale()
    local lang = Config.Language or 'tr'
    local fileContent = LoadResourceFile(GetCurrentResourceName(), ('locales/%s.json'):format(lang))
    if fileContent then
        local ok, parsed = pcall(json.decode, fileContent)
        if ok and parsed then
            Locales = parsed
        else
            print('^1[nt-progress] Dil dosyası JSON formatı geçersiz!^7')
        end
    else
        print(('^1[nt-progress] Dil dosyası bulunamadı: locales/%s.json^7'):format(lang))
    end
end

CreateThread(function()
    LoadLocale()
end)

local function FormatLabel(label)
    if not label or label == "" then
        return Locales['working'] or "İş yapılıyor.."
    end

    -- ox_inventory / ox_lib'den gelen "%s Kullanıyorsun" -> "Su içiliyor.." veya "%s Kullanılıyor.."
    local itemName = label:match("^(.*) Kullanıyorsun$") or label:match("^(.*) Kullanılıyor$")
    if itemName then
        local lowerName = itemName:lower()
        if lowerName == "water" or lowerName == "su" then
            return Locales['drinking'] or "Su içiliyor.."
        elseif lowerName == "bread" or lowerName == "sandwich" or lowerName == "food" or lowerName == "ekmek" or lowerName == "sandviç" or lowerName == "yemek" then
            return Locales['eating'] or "Yemek yeniyor.."
        else
            local template = Locales['using'] or "%s Kullanılıyor..."
            local ok, formatted = pcall(string.format, template, itemName)
            return ok and formatted or template
        end
    end

    return label
end

-------------------------------------------------
-- CLEANUP
-------------------------------------------------

--- Tüm progress state'i sıfırla
local function CleanupProgress()
    progressActive = false
    progressData = nil

    -- Animasyon durdur, propları sil
    StopProgressAnim()
    DeleteProgressProps()
end

-------------------------------------------------
-- CANCEL
-------------------------------------------------

--- Progress'i dışarıdan iptal et
local function CancelProgressInternal()
    if not progressActive then return end

    local p = progressPromise
    CleanupProgress()

    -- NUI'ya iptal gönder
    SendNUIMessage({ action = 'cancel' })

    -- Promise'i çöz (false = iptal edildi)
    if p then
        progressPromise = nil
        p:resolve(false)
    end
end

-------------------------------------------------
-- NUI CALLBACKS
-------------------------------------------------

--- NUI'dan progress tamamlandı sinyali
RegisterNUICallback('progressComplete', function(_, cb)
    cb('ok')
    if not progressActive then return end

    local p = progressPromise
    CleanupProgress()

    if p then
        progressPromise = nil
        p:resolve(true)
    end
end)

--- NUI'dan iptal sinyali (opsiyonel, NUI tarafından tetiklenebilir)
RegisterNUICallback('progressCancel', function(_, cb)
    cb('ok')
    CancelProgressInternal()
end)

-------------------------------------------------
-- KONTROL DEVRE DIŞI BIRAKMA
-------------------------------------------------

--- Belirtilen kontrolleri progress boyunca devre dışı bırak
---@param data table Progress verileri (disable tablosu içerir)
local function DisableControlsThread(data)
    local disable = data and data.disable
    if not disable then return end

    CreateThread(function()
        local interval = Config.DisableControlInterval or 0

        while progressActive do
            -- Hareket
            if disable.move then
                DisableControlAction(0, 30, true)  -- MoveLeftRight
                DisableControlAction(0, 31, true)  -- MoveUpDown
                DisableControlAction(0, 36, true)  -- Duck
                DisableControlAction(0, 21, true)  -- Sprint
                DisableControlAction(0, 22, true)  -- Jump
                DisableControlAction(0, 44, true)  -- Cover
                DisableControlAction(0, 37, true)  -- SelectWeapon
            end

            -- Araç
            if disable.car then
                DisableControlAction(0, 63, true)  -- VehMoveLeftRight
                DisableControlAction(0, 64, true)  -- VehMoveUpDown
                DisableControlAction(0, 71, true)  -- VehAccelerate
                DisableControlAction(0, 72, true)  -- VehBrake
                DisableControlAction(0, 75, true)  -- VehExit
            end

            -- Savaş
            if disable.combat then
                DisableControlAction(0, 24, true)  -- Attack
                DisableControlAction(0, 25, true)  -- Aim
                DisableControlAction(0, 47, true)  -- DetailedInfo (Weapon)
                DisableControlAction(0, 58, true)  -- ThrowGrenade
                DisableControlAction(0, 140, true) -- MeleeAttackLight
                DisableControlAction(0, 141, true) -- MeleeAttackHeavy
                DisableControlAction(0, 142, true) -- MeleeAttackAlternate
                DisableControlAction(0, 143, true) -- MeleeBlock
                DisableControlAction(0, 263, true) -- Attack2
                DisablePlayerFiring(PlayerId(), true)
            end

            -- Mouse
            if disable.mouse then
                DisableControlAction(0, 1, true)   -- LookLeftRight
                DisableControlAction(0, 2, true)   -- LookUpDown
                DisableControlAction(0, 106, true) -- VehMouseControlOverride
            end

            Wait(interval)
        end
    end)
end

-------------------------------------------------
-- İPTAL TUŞU DİNLEME
-------------------------------------------------

--- canCancel aktifse iptal tuşlarını dinle (ESC / BACKSPACE - Config.CancelKeys)
---@param canCancel boolean
local function CancelKeyThread(canCancel)
    if not canCancel then return end

    CreateThread(function()
        while progressActive do
            for _, key in ipairs(Config.CancelKeys) do
                if IsDisabledControlJustPressed(0, key) or IsControlJustPressed(0, key) then
                    CancelProgressInternal()
                    return
                end
            end
            Wait(0)
        end
    end)
end

-------------------------------------------------
-- X TUŞU (RESMİ KEYMAPPING)
-------------------------------------------------
--[[
    ESC/BACKSPACE farklı olarak X tuşu, ham "control polling" yerine FiveM'in
    kendi RegisterCommand + RegisterKeyMapping sistemiyle bağlanır. Böylece:
      - Ayarlar > Tuş Atamaları > FiveM menüsünde "İşlemi İptal Et" olarak görünür
      - Oyuncu isterse tuşu kendi tercihine göre değiştirebilir
      - Native control ID'lerine (araç/silah context'i vb.) bağımlı kalmaz
]]

RegisterCommand('nt-progress:cancel', function()
    if progressActive and progressData and progressData.canCancel then
        CancelProgressInternal()
    end
end, false)

CreateThread(function()
    while Locales['cancel_progress'] == nil and Locales['working'] == nil do
        Wait(0)
    end

    RegisterKeyMapping('nt-progress:cancel', Locales['cancel_progress'] or 'İşlemi İptal Et', 'keyboard', 'x')
end)

-------------------------------------------------
-- ANA PROGRESS FONKSİYONU
-------------------------------------------------

--- Progress başlat (hem bar hem circle için)
---@param data table Progress parametreleri (duration, label, canCancel, disable, anim, prop, propTwo, position, useWhileDead...)
---@param isCircle boolean Circle modunda mı
---@return boolean success Tamamlandıysa true, iptal edildiyse false
local function StartProgress(data, isCircle)
    -- Mutex: zaten aktif bir progress varsa reddet
    if progressActive then
        return false
    end

    data = data or {}

    -- Ölü kontrol
    local ped = PlayerPedId()
    if not data.useWhileDead and IsEntityDead(ped) then
        return false
    end

    -- Durum güncelle
    progressActive = true
    progressData = data

    -- Promise oluştur
    local p = promise.new()
    progressPromise = p

    -- Animasyon başlat
    if data.anim then
        PlayProgressAnim(data.anim)
    end

    -- Prop ekle
    SetupProgressProps(data.prop, data.propTwo)

    -- UI Yapılandırması ve konum override
    local uiConfig = {}
    for k, v in pairs(Config.UI) do
        uiConfig[k] = v
    end
    if data.position then
        uiConfig.position = data.position
    end

    -- NUI'ya gönder
    SendNUIMessage({
        action = 'start',
        duration = data.duration,
        label = FormatLabel(data.label),
        canCancel = data.canCancel or false,
        isCircle = isCircle or false,
        ui = uiConfig,
        cancelHint = Locales['cancel_hint'] or "İptal etmek için ESC basın"
    })

    -- Kontrol devre dışı bırakma thread'i
    DisableControlsThread(data)

    -- İptal tuş dinleme thread'i
    CancelKeyThread(data.canCancel)

    -- Promise sonucunu bekle (Citizen.Await)
    local result = Citizen.Await(p)
    return result
end

-------------------------------------------------
-- ox_lib UYUMLULUĞU HAKKINDA ÖNEMLİ NOT
-------------------------------------------------
--[[
    Burada kasıtlı olarak "lib global'inin oluşmasını bekleyen" bir kod YOK.
    Sebebi teknik: FiveM'de shared_script '@ox_lib/init.lua' ile içeri alınan
    kod, onu import eden HER kaynağın kendi Lua ortamında AYRI AYRI derlenir.
    nt-progress ox_lib'i import ETMEDİĞİ için (bilinçli tercih — zorunlu
    bağımlılık istemiyoruz), kendi bağlamında bir 'lib' değişkeni asla
    oluşmaz; dolayısıyla "lib'i bekle" tarzı bir çözüm hiçbir zaman çalışmaz.

    lib.progressBar/progressCircle/progressActive/cancelProgress çağrılarını
    GERÇEKTEN yakalamanın tek güvenilir yolu, ox_lib'in kendi kaynak dosyasını
    (resource/interface/client/progress.lua) yamalamaktır — bu, topluluğun
    ox_lib üzerinde bu tür entegrasyonlar için kullandığı standart yöntemdir.
    Bu işlem server/main.lua içinde (opsiyonel, Config.AutoPatchOxLib) veya
    README'de anlatılan manuel adımla yapılır. Detaylar için README.md'ye
    bakın.
]]

-------------------------------------------------
-- SUNUCUDAN TETİKLENEN İSTEKLER (Server-Side Bridge, opsiyonel)
-------------------------------------------------
--[[
    Başka bir resource'un SUNUCU tarafı, server/main.lua export'ları üzerinden
    belirli bir oyuncuda progress bar tetikleyebilir (örn. crafting, tamir,
    kazı gibi sunucu-otoriteli sistemler). Bu iki event o isteği karşılar.
    server/main.lua kullanılmıyorsa bu event'ler hiç tetiklenmez ve herhangi
    bir etkisi olmaz — standalone çalışmayı hiçbir şekilde etkilemez.
]]

RegisterNetEvent('nt-progress:client:start')
AddEventHandler('nt-progress:client:start', function(requestId, data, isCircle)
    local result = StartProgress(data, isCircle)
    TriggerServerEvent('nt-progress:server:result', requestId, result)
end)

RegisterNetEvent('nt-progress:client:cancel')
AddEventHandler('nt-progress:client:cancel', function()
    CancelProgressInternal()
end)

-------------------------------------------------
-- EXPORT'LAR (İstemci Taraflı Entegrasyon)
-------------------------------------------------

exports('Progress', function(data)
    return StartProgress(data, false)
end)

exports('ProgressCircle', function(data)
    return StartProgress(data, true)
end)

exports('IsActive', function()
    return progressActive
end)

exports('Cancel', function()
    CancelProgressInternal()
end)

-------------------------------------------------
-- KAYNAK DURDURMA TEMİZLİĞİ
-------------------------------------------------

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    if progressActive then
        CleanupProgress()
        SendNUIMessage({ action = 'cancel' })
    end
end)
