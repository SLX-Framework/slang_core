local isInSafeZone = false
local currentZoneName = nil
local nearZone = false
local cachedZones = {}
local zoneCount = 0

local SPAWN_RADIUS = 50.0
local BUBBLE_COLOR = { r = 0, g = 255, b = 0, a = 30 }
local BUBBLE_FADE = 15.0

---@return boolean
function IsInSafeZone()
    return isInSafeZone
end

---@return string|nil
function GetSafeZoneName()
    return currentZoneName
end

exports('IsInSafeZone', function() return isInSafeZone end)
exports('GetSafeZoneName', function() return currentZoneName end)

local function BuildZones()
    local zones = {}

    if SlangConfig.SpawnPoints then
        for i = 1, #SlangConfig.SpawnPoints do
            local sp = SlangConfig.SpawnPoints[i]
            if sp.coords then
                zones[#zones + 1] = {
                    name     = sp.name or sp.id,
                    x        = sp.coords.x,
                    y        = sp.coords.y,
                    z        = sp.coords.z,
                    radius   = SPAWN_RADIUS,
                    radiusSq = SPAWN_RADIUS * SPAWN_RADIUS,
                }
            end
        end
    end

    return zones
end

CreateThread(function()
    cachedZones = BuildZones()
    zoneCount = #cachedZones
    if zoneCount == 0 then return end

    for i = 1, zoneCount do
        local z = cachedZones[i]
        local radiusBlip = AddBlipForRadius(z.x, z.y, z.z, z.radius)
        SetBlipColour(radiusBlip, 2)
        SetBlipAlpha(radiusBlip, 80)
        local pointBlip = AddBlipForCoord(z.x, z.y, z.z)
        SetBlipSprite(pointBlip, 310)
        SetBlipColour(pointBlip, 2)
        SetBlipScale(pointBlip, 0.8)
        SetBlipAsShortRange(pointBlip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName('Safezone')
        EndTextCommandSetBlipName(pointBlip)
    end

    local bubbleR, bubbleG, bubbleB, bubbleA = BUBBLE_COLOR.r, BUBBLE_COLOR.g, BUBBLE_COLOR.b, BUBBLE_COLOR.a
    local playerId = PlayerId()

    for i = 1, zoneCount do
        local z = cachedZones[i]
        z.fadeSq = (z.radius + BUBBLE_FADE) * (z.radius + BUBBLE_FADE)
    end

    while true do
        local ped = PlayerPedId()
        local px, py, pz = table.unpack(GetEntityCoords(ped))
        local foundZone = nil
        local isNear = false

        for i = 1, zoneCount do
            local z = cachedZones[i]
            local dx = px - z.x
            local dy = py - z.y
            local dz = pz - z.z
            local distSq3D = dx * dx + dy * dy + dz * dz

            if distSq3D < z.radiusSq then
                foundZone = z.name

                DisableControlAction(0, 24, true)
                DisableControlAction(0, 25, true)
                DisableControlAction(0, 45, true)
                DisableControlAction(0, 69, true)
                DisableControlAction(0, 70, true)
                DisableControlAction(0, 92, true)
                DisableControlAction(0, 114, true)
                DisableControlAction(0, 140, true)
                DisableControlAction(0, 141, true)
                DisableControlAction(0, 142, true)
                DisableControlAction(0, 257, true)
                DisableControlAction(0, 263, true)
                DisableControlAction(0, 264, true)
                DisableControlAction(0, 331, true)
                DisableControlAction(0, 344, true)
                SetEntityInvincible(ped, true)
                SetPedMoveRateOverride(ped, 3.0)

                if IsPlayerFreeAiming(playerId) then
                    DisablePlayerFiring(playerId, true)
                end
            end

            if distSq3D < z.fadeSq then
                local dist3D = math.sqrt(distSq3D)
                local edgeDist = dist3D - z.radius
                if edgeDist < BUBBLE_FADE then
                    isNear = true
                    local alpha = bubbleA
                    if edgeDist > 0.0 then
                        alpha = math.floor(bubbleA * (1.0 - edgeDist / BUBBLE_FADE))
                    end
                    if alpha > 0 then
                        DrawMarker(
                            28,
                            z.x, z.y, z.z,
                            0.0, 0.0, 0.0,
                            0.0, 0.0, 0.0,
                            z.radius, z.radius, z.radius,
                            bubbleR, bubbleG, bubbleB, alpha,
                            false, false, 2, false, nil, nil, false
                        )
                    end
                end
            end
        end

        if foundZone and not isInSafeZone then
            isInSafeZone = true
            currentZoneName = foundZone
        elseif not foundZone and isInSafeZone then
            isInSafeZone = false
            currentZoneName = nil
            SetEntityInvincible(PlayerPedId(), false)
        end

        nearZone = isNear

        if isInSafeZone or isNear then
            Wait(0)
        else
            Wait(500)
        end
    end
end)
