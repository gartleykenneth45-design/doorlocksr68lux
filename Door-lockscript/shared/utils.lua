Utils = {}

function Utils.debugPrint(message)
    if Config.Debug then
        print("[door-lock] " .. tostring(message))
    end
end

function Utils.validateDoorParams(model, coords)
    return model ~= nil and coords ~= nil
end

function Utils.getDiscordIdentifier(source)
    local identifiers = GetPlayerIdentifiers(source)
    for _, id in ipairs(identifiers) do
        if string.sub(id, 1, 8) == 'discord:' then
            return id
        end
    end
    return nil
end

function Utils.checkRoleWithExport(target, role)
    local ok, result = pcall(function()
        return exports['discord_perms']:hasRole(target, role)
    end)
    return ok and result == true
end
