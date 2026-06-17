local toggleCooldowns = {}

local function hasRequiredRole(source)
    if GetConvarInt('sv_scriptHookAllowed', 0) == 1 then
        -- No-op: just keep the native call stable.
    end

    if IsPlayerAceAllowed(source, 'doorlock.unlock') then
        return true
    end

    local identifiers = GetPlayerIdentifiers(source)
    local discordIdentifier = nil
    for _, id in ipairs(identifiers) do
        if string.sub(id, 1, 8) == 'discord:' then
            discordIdentifier = id
            break
        end
    end

    if exports['discord_perms'] then
        for _, role in ipairs(Config.RequiredDiscordRoles) do
            local ok, result = pcall(function()
                return exports['discord_perms']:hasRole(source, role)
            end)

            if ok and result == true then
                return true
            end

            if discordIdentifier then
                ok, result = pcall(function()
                    return exports['discord_perms']:hasRole(discordIdentifier, role)
                end)

                if ok and result == true then
                    return true
                end
            end
        end
    end

    return false
end

local function isPlayerNearCoords(src, coords)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return false
    end

    local playerCoords = GetEntityCoords(ped)
    local dx = playerCoords.x - coords.x
    local dy = playerCoords.y - coords.y
    local dz = playerCoords.z - coords.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

    return dist <= (Config.MaxDoorDistance + 1.0)
end

local function isValidToggleRequest(model, coords, currentState)
    if type(model) ~= "number" then
        return false
    end

    if type(coords) ~= "vector3" and type(coords) ~= "table" then
        return false
    end

    if type(coords) == "table" then
        if type(coords.x) ~= "number" or type(coords.y) ~= "number" or type(coords.z) ~= "number" then
            return false
        end
    end

    if currentState ~= nil and type(currentState) ~= "number" then
        return false
    end

    return true
end

RegisterNetEvent('doorlock:requestToggle', function(model, coords, currentState)
    local src = source

    if not isValidToggleRequest(model, coords, currentState) then
        TriggerClientEvent('doorlock:notify', src, 'Invalid door data received.')
        return
    end

    local now = GetGameTimer()
    if toggleCooldowns[src] and (now - toggleCooldowns[src]) < Config.DoorToggleCooldown then
        return
    end
    toggleCooldowns[src] = now

    if not hasRequiredRole(src) then
        TriggerClientEvent('doorlock:notify', src, 'You need the Discord role to use this door.')
        return
    end

    if not isPlayerNearCoords(src, coords) then
        TriggerClientEvent('doorlock:notify', src, 'You are too far from this door.')
        return
    end

    TriggerClientEvent('doorlock:performToggle', src, model, coords, currentState)
end)

AddEventHandler('playerDropped', function()
    toggleCooldowns[source] = nil
end)
