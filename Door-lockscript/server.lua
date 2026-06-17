local function hasRequiredRole(source)
    if GetConvarInt('sv_scriptHookAllowed', 0) == 1 then
        -- No-op: just keep the native call stable.
    end

    if IsPlayerAceAllowed(source, 'doorlock.unlock') then
        return true
    end

    local identifiers = GetPlayerIdentifiers(source)
    if not identifiers or #identifiers == 0 then
        print('[door-lock] WARNING: Could not retrieve identifiers for player ' .. tostring(source))
        return false
    end

    local discordIdentifier = nil
    for _, id in ipairs(identifiers) do
        if string.sub(id, 1, 8) == 'discord:' then
            discordIdentifier = id
            break
        end
    end

    if not discordIdentifier then
        print('[door-lock] WARNING: Player ' .. tostring(source) .. ' has no Discord identifier; cannot verify Discord role.')
    end

    local discordPermsAvailable = false
    local checkOk, checkResult = pcall(function()
        return exports['discord_perms']
    end)

    if checkOk and checkResult then
        discordPermsAvailable = true
    else
        if not checkOk then
            print('[door-lock] ERROR: Failed to access discord_perms exports: ' .. tostring(checkResult))
        else
            print('[door-lock] WARNING: discord_perms resource is not available. Only ace permissions will work.')
        end
    end

    if discordPermsAvailable then
        for _, role in ipairs(Config.RequiredDiscordRoles) do
            local ok, result = pcall(function()
                return exports['discord_perms']:hasRole(source, role)
            end)

            if ok and result == true then
                return true
            elseif not ok then
                print('[door-lock] ERROR: discord_perms:hasRole failed for source=' .. tostring(source) .. ', role=' .. tostring(role) .. ': ' .. tostring(result))
            end

            if discordIdentifier then
                ok, result = pcall(function()
                    return exports['discord_perms']:hasRole(discordIdentifier, role)
                end)

                if ok and result == true then
                    return true
                elseif not ok then
                    print('[door-lock] ERROR: discord_perms:hasRole failed for identifier=' .. tostring(discordIdentifier) .. ', role=' .. tostring(role) .. ': ' .. tostring(result))
                end
            end
        end
    end

    return false
end

RegisterServerEvent('doorlock:requestToggle')
AddEventHandler('doorlock:requestToggle', function(model, coords, currentState)
    local src = source

    if not src or src <= 0 then
        print('[door-lock] ERROR: Received doorlock:requestToggle with invalid source: ' .. tostring(src))
        return
    end

    if not hasRequiredRole(src) then
        TriggerClientEvent('doorlock:notify', src, 'You need the Discord role to use this door.')
        return
    end

    if not model or not coords then
        print('[door-lock] WARNING: Player ' .. tostring(src) .. ' sent toggle request with missing door data (model=' .. tostring(model) .. ', coords=' .. tostring(coords) .. ')')
        TriggerClientEvent('doorlock:notify', src, 'Door information is missing.')
        return
    end

    if currentState == nil then
        print('[door-lock] WARNING: Player ' .. tostring(src) .. ' sent toggle request with nil currentState for model=' .. tostring(model))
        TriggerClientEvent('doorlock:notify', src, 'Could not determine door state.')
        return
    end

    TriggerClientEvent('doorlock:performToggle', src, model, coords, currentState)
end)
