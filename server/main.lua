--[[
    nt-progress - Server Bridge (opsiyonel)
    ------------------------------------------------
    nt-progress istemci tarafında tamamen bağımsız çalışır; bu dosya olmadan
    da hiçbir sorun yaşanmaz. Bu dosya SADECE başka bir resource'un SUNUCU
    tarafının (örn. crafting, tamir, kazı gibi sunucu-otoriteli bir sistemin)
    belirli bir oyuncuda progress bar tetiklemek istemesi durumunda devreye
    girer — FiveM'de client export'lar sunucudan doğrudan çağrılamadığı için
    bu köprü, server -> client -> server gidiş-dönüşünü yönetir.

    Kullanım (başka bir resource'un sunucu script'inden):

        local success = exports['nt-progress']:Progress(source, {
            duration = 5000,
            label = 'Tamir ediliyor...',
            canCancel = true,
            disable = { move = true, combat = true },
        })

        local success = exports['nt-progress']:ProgressCircle(source, {
            duration = 3000,
            label = 'Aranıyor...',
        })

        exports['nt-progress']:Cancel(source)

    Güvenlik notu: Bu köprü yalnızca progress UI'ının sonucunu (true/false)
    taşır. Asıl işlemin (item verme, para ekleme, XP vb.) geçerliliğini HER
    ZAMAN kendi sunucu script'inizde ayrıca doğrulayın — progress bar'ın
    tamamlanmış olması tek başına bir yetkilendirme kanıtı değildir.
    Sonuç event'i, isteğin gönderildiği oyuncu dışında biri tarafından
    tetiklenirse yok sayılır (spoofing'e karşı temel koruma).
]]

-------------------------------------------------
-- ox_lib OTOMATİK YÖNLENDİRME (OPSİYONEL, Config.AutoPatchOxLib)
-------------------------------------------------
--[[
    NEDEN BURADA VE NEDEN GEREKLİ?
    ox_lib'i "shared_script '@ox_lib/init.lua'" ile import eden HER kaynak,
    o kodu kendi Lua ortamında AYRI AYRI derler. Yani lib.progressBar,
    nt-progress'in dışarıdan asla erişemeyeceği, her kaynağa özel bağımsız
    bir kopyadır. Bunu GERÇEKTEN yakalamanın (ve nt-progress'i ox_lib'e
    bağımlı yapmadan) tek yolu, ox_lib'in kendi kaynak dosyasını
    (resource/interface/client/progress.lua) yamalamaktır. Bu, ox_lib
    topluluğunda benzer entegrasyonlar için resmi olarak da önerilen
    yöntemdir.

    GÜVENLİK KISITLAMASI (ÖNEMLİ):
    FiveM'in sandbox'ı, bir kaynağın başka bir kaynağın dosyasına varsayılan
    olarak yazmasını ENGELLER. Bu yüzden bu blok yalnızca server.cfg'nize
    şunu eklediyseniz çalışır:

        add_filesystem_permission nt-progress write ox_lib

    Bu satırı eklemediyseniz native sessizce başarısız olur; hiçbir hata,
    hiçbir hasar oluşmaz — sadece yama uygulanmaz. Bu durumda README.md'deki
    MANUEL patch adımını (tek seferlik, %100 güvenilir) kullanın.

    NASIL YAMALAR?
    Dosyanın TAMAMINI silip yeniden yazmaz. Sadece
    "function lib.progressBar(data)" gibi fonksiyon imzalarının HEMEN
    ALTINA tek satırlık bir "return exports['nt-progress']:..." ekler.
    Orijinal kodun geri kalanı silinmez, sadece o satırdan sonrası artık
    çalışma zamanında erişilemez hale gelir (dead code, zararsız). Böylece
    ox_lib sürüm farklarına karşı da mümkün olduğunca güvenlidir.

    Yama YALNIZCA ondan SONRA (RESTART İLE) başlayan/importlayan kaynaklar
    için geçerli olur. İlk kurulumda bir kere "restart ox_lib" yapmanız
    gerekir. ox_lib güncellendiğinde dosya orijinaline döner; nt-progress
    bir sonraki başlangıcında yamayı otomatik olarak tekrar uygular.
]]

local OX_LIB_PROGRESS_FILE = 'resource/interface/client/progress.lua'
local PATCH_MARKER = '-- [nt-progress-auto-patch]'

local PATCH_TARGETS = {
    { fn = 'lib.progressBar',    export = "exports['nt-progress']:Progress(data)" },
    { fn = 'lib.progressCircle', export = "exports['nt-progress']:ProgressCircle(data)" },
    { fn = 'lib.progressActive', export = "exports['nt-progress']:IsActive()" },
    { fn = 'lib.cancelProgress', export = "exports['nt-progress']:Cancel()" },
}

local function PatchOxLibProgress()
    if not Config.AutoPatchOxLib then return end
    if GetResourceState('ox_lib') == 'missing' then return end

    local content = LoadResourceFile('ox_lib', OX_LIB_PROGRESS_FILE)
    if not content then
        print(('^3[nt-progress]^7 ox_lib bulundu ancak "%s" okunamadi (dosya yolu ox_lib surumunuzde farkli olabilir). README\'deki manuel adimi kullanin.'):format(OX_LIB_PROGRESS_FILE))
        return
    end

    if content:find(PATCH_MARKER, 1, true) then
        return -- zaten yamali, tekrar yamalama
    end

    local patched = content
    local patchedAny = false

    for _, target in ipairs(PATCH_TARGETS) do
        local escapedName = (target.fn:gsub('%.', '%%.'))
        local pattern = 'function%s+' .. escapedName .. '%s*%b()'
        local signature = patched:match(pattern)

        if signature then
            local insertion = signature .. ('\n    %s\n    do return %s end'):format(PATCH_MARKER, target.export)
            insertion = (insertion:gsub('%%', '%%%%'))
            patched = (patched:gsub(pattern, insertion, 1))
            patchedAny = true
        end
    end

    if not patchedAny then
        print('^1[nt-progress]^7 ox_lib progress.lua yapisi taninmadi, otomatik yama uygulanamadi. README\'deki manuel adimi uygulayin.')
        return
    end

    -- Orijinal dosyayı bir kere yedekle (geri dönmek isterseniz)
    local hasBackup = LoadResourceFile('ox_lib', OX_LIB_PROGRESS_FILE .. '.nt-progress-backup')
    if not hasBackup then
        SaveResourceFile('ox_lib', OX_LIB_PROGRESS_FILE .. '.nt-progress-backup', content, -1)
    end

    local ok = SaveResourceFile('ox_lib', OX_LIB_PROGRESS_FILE, patched, -1)
    if ok then
        print('^2[nt-progress]^7 ox_lib basariyla yamalandi. Aktif olmasi icin BIR KEZ "restart ox_lib" calistirin.')
    else
        print('^1[nt-progress]^7 ox_lib dosyasina yazilamadi. server.cfg dosyaniza şunu ekleyin: add_filesystem_permission nt-progress write ox_lib')
    end
end

CreateThread(PatchOxLibProgress)

local pendingRequests = {} -- [requestId] = { promise = promise, source = playerServerId }
local requestCounter = 0

local function GenerateRequestId()
    requestCounter = requestCounter + 1
    return requestCounter
end

--- Belirli bir oyuncuda progress başlat ve sonucu bekle
---@param source number Oyuncunun server ID'si
---@param data table Progress verileri (client export'u ile aynı format)
---@param isCircle boolean|nil Circle modu
---@return boolean success Tamamlandıysa true, iptal/hata durumunda false
local function StartServerProgress(source, data, isCircle)
    source = tonumber(source)
    if not source or source <= 0 then
        print('^1[nt-progress] Gecersiz "source" ile server-side progress cagrildi.^7')
        return false
    end

    local requestId = GenerateRequestId()
    local p = promise.new()
    pendingRequests[requestId] = { promise = p, source = source }

    TriggerClientEvent('nt-progress:client:start', source, requestId, data, isCircle or false)

    local result = Citizen.Await(p)
    return result
end

RegisterNetEvent('nt-progress:server:result')
AddEventHandler('nt-progress:server:result', function(requestId, result)
    local req = pendingRequests[requestId]
    if not req then return end

    -- Güvenlik: sonucu sadece isteğin gönderildiği oyuncu bildirebilir
    if req.source ~= source then return end

    pendingRequests[requestId] = nil
    req.promise:resolve(result and true or false)
end)

-- Oyuncu ayrılırsa ona ait bekleyen istekleri iptal et (sonsuza kadar asılı kalmasın)
AddEventHandler('playerDropped', function()
    local src = source
    for requestId, req in pairs(pendingRequests) do
        if req.source == src then
            pendingRequests[requestId] = nil
            req.promise:resolve(false)
        end
    end
end)

exports('Progress', function(source, data)
    return StartServerProgress(source, data, false)
end)

exports('ProgressCircle', function(source, data)
    return StartServerProgress(source, data, true)
end)

exports('Cancel', function(source)
    source = tonumber(source)
    if not source or source <= 0 then return end
    TriggerClientEvent('nt-progress:client:cancel', source)
end)
