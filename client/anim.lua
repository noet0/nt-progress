--[[
    nt-progress - Animation & Prop Handler
    Animasyon oynatma, prop ekleme/silme işlemleri.
    Tamamen bağımsız (standalone) — harici kütüphaneye (ox_lib vb.) ihtiyaç duymaz.
]]

local currentAnimDict = nil
local currentAnimClip = nil
local currentScenario = false
local propEntity = nil
local propTwoEntity = nil

-------------------------------------------------
-- YARDIMCI YÜKLEME FONKSİYONLARI (native FiveM, harici kütüphane gerektirmez)
-------------------------------------------------

--- Animasyon sözlüğünü güvenli şekilde (senkron) yükle
---@param dict string
local function EnsureAnimDict(dict)
    if not dict or dict == '' then return end
    if HasAnimDictLoaded(dict) then return end

    RequestAnimDict(dict)

    local attempts = 0
    while not HasAnimDictLoaded(dict) and attempts < 300 do -- maks. ~5 saniye
        Wait(0)
        attempts = attempts + 1
    end

    if not HasAnimDictLoaded(dict) then
        print(('^1[nt-progress] Animasyon sozlugu yuklenemedi: %s^7'):format(dict))
    end
end

--- Prop modelini güvenli şekilde (senkron) yükle
---@param model number
local function EnsureModel(model)
    if not model or model == 0 then return end
    if HasModelLoaded(model) then return end

    RequestModel(model)

    local attempts = 0
    while not HasModelLoaded(model) and attempts < 300 do -- maks. ~5 saniye
        Wait(0)
        attempts = attempts + 1
    end

    if not HasModelLoaded(model) then
        print(('^1[nt-progress] Model yuklenemedi: %s^7'):format(tostring(model)))
    end
end

-------------------------------------------------
-- ANIMASYON
-------------------------------------------------

--- Progress sırasında animasyon oynat
---@param data table|nil Animasyon verileri {dict, clip, flags, scenario}
function PlayProgressAnim(data)
    if not data then return end

    local ped = PlayerPedId()

    -- Senaryo modu
    if data.scenario then
        TaskStartScenarioInPlace(ped, data.scenario, 0, true)
        currentScenario = true
        return
    end

    -- Animasyon modu
    if data.dict and data.clip then
        EnsureAnimDict(data.dict)

        local flags = data.flags or 49
        local blendIn = data.blendIn or 3.0
        local blendOut = data.blendOut or 1.0
        local duration = data.duration or -1
        local playbackRate = data.playbackRate or 0
        local lockX = data.lockX or false
        local lockY = data.lockY or false
        local lockZ = data.lockZ or false

        TaskPlayAnim(ped, data.dict, data.clip, blendIn, blendOut, duration, flags, playbackRate, lockX, lockY, lockZ)

        currentAnimDict = data.dict
        currentAnimClip = data.clip
    end
end

--- Çalışan animasyonu durdur
function StopProgressAnim()
    local ped = PlayerPedId()

    if currentScenario then
        ClearPedTasks(ped)
        currentScenario = false
    end

    if currentAnimDict and currentAnimClip then
        StopAnimTask(ped, currentAnimDict, currentAnimClip, 1.0)
        currentAnimDict = nil
        currentAnimClip = nil
    end
end

-------------------------------------------------
-- PROP (NESNE) YÖNETİMİ
-------------------------------------------------

--- Bir prop oluştur ve oyuncuya bağla
---@param data table Prop verileri {model, bone, pos, rot}
---@return number|nil entity Oluşturulan prop entity ID
local function AttachProp(data)
    if not data or not data.model then return nil end

    local ped = PlayerPedId()
    local model = type(data.model) == 'string' and joaat(data.model) or data.model

    EnsureModel(model)

    if not HasModelLoaded(model) then
        return nil
    end

    local coords = GetEntityCoords(ped)
    local entity = CreateObject(model, coords.x, coords.y, coords.z, true, true, true)

    if not DoesEntityExist(entity) then
        SetModelAsNoLongerNeeded(model)
        return nil
    end

    local bone = data.bone or 60309
    local pos = data.pos or vec3(0.0, 0.0, 0.0)
    local rot = data.rot or vec3(0.0, 0.0, 0.0)

    AttachEntityToEntity(
        entity, ped,
        GetPedBoneIndex(ped, bone),
        pos.x, pos.y, pos.z,
        rot.x, rot.y, rot.z,
        true, true, false, true, 0, true
    )

    SetModelAsNoLongerNeeded(model)
    return entity
end

--- Bir prop'u güvenli sil
---@param entity number|nil
local function SafeDeleteProp(entity)
    if entity and DoesEntityExist(entity) then
        DetachEntity(entity, true, true)
        DeleteEntity(entity)
    end
end

--- İki prop'u oluştur ve bağla
---@param prop table|nil Birinci prop verileri
---@param propTwo table|nil İkinci prop verileri
function SetupProgressProps(prop, propTwo)
    if prop then
        propEntity = AttachProp(prop)
    end
    if propTwo then
        propTwoEntity = AttachProp(propTwo)
    end
end

--- Tüm propları temizle
function DeleteProgressProps()
    SafeDeleteProp(propEntity)
    propEntity = nil

    SafeDeleteProp(propTwoEntity)
    propTwoEntity = nil
end
