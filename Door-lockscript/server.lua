local function hasRequiredRole(source)
    if GetConvarInt('sv_scriptHookAllowed', 0) == 1 then
        -- No-op: just keep the native call stable.
    end

    if IsPlayerAceAllowed(source, 'doorlock.unlock') then
        return true
    end

    local discordIdentifier = Utils.getDiscordIdentifier(source)

    if exports['discord_perms'] then
        for _, role in ipairs(Config.RequiredDiscordRoles) do
            if Utils.checkRoleWithExport(source, role) then
                return true
            end

            if discordIdentifier and Utils.checkRoleWithExport(discordIdentifier, role) then
                return true
            end
        end
    end

    return false
end

RegisterServerEvent('doorlock:requestToggle')
AddEventHandler('doorlock:requestToggle', function(model, coords, currentState)
    local src = source

    if not hasRequiredRole(src) then
        ServerHelpers.notifyClient(src, 'You need the Discord role to use this door.')
        return
    end

    if not Utils.validateDoorParams(model, coords) then
        ServerHelpers.notifyClient(src, 'Door information is missing.')
        return
    end

    TriggerClientEvent('doorlock:performToggle', src, model, coords, currentState)
end)
