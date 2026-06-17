-- Mock layer for FiveM natives so tests can run outside the game engine.

local M = {}

-- Storage for spies and state ---------------------------------------------------

M._registeredEvents = {}
M._registeredCommands = {}
M._registeredKeyMappings = {}
M._triggeredClientEvents = {}
M._triggeredServerEvents = {}
M._notificationTexts = {}
M._doorStates = {}
M._acePermissions = {}
M._playerIdentifiers = {}
M._convarInts = {}
M._exports = {}

-- Raycast state (settable per-test)
M._rayHit = false
M._rayEntity = 0

-- Entity state (settable per-test)
M._entityExists = true
M._entityModel = 0
M._entityCoords = { x = 0, y = 0, z = 0 }

-- Player state
M._playerPedId = 1
M._pedCoords = { x = 0, y = 0, z = 0 }
M._pedForward = { x = 1, y = 0, z = 0 }

-- Door state returned by GetStateOfClosestDoorOfType (nil = not a door)
M._closestDoorState = 0

-- Game timer
M._gameTimer = 0

-- Reset all state between tests
function M.reset()
    M._registeredEvents = {}
    M._registeredCommands = {}
    M._registeredKeyMappings = {}
    M._triggeredClientEvents = {}
    M._triggeredServerEvents = {}
    M._notificationTexts = {}
    M._doorStates = {}
    M._acePermissions = {}
    M._playerIdentifiers = {}
    M._convarInts = {}
    M._exports = {}

    M._rayHit = false
    M._rayEntity = 0
    M._entityExists = true
    M._entityModel = 0
    M._entityCoords = { x = 0, y = 0, z = 0 }

    M._playerPedId = 1
    M._pedCoords = { x = 0, y = 0, z = 0 }
    M._pedForward = { x = 1, y = 0, z = 0 }

    M._closestDoorState = 0
    M._gameTimer = 0
end

-- Install mocks into the global namespace --------------------------------------

function M.install()
    -- Shared natives -------------------------------------------------------
    _G.GetConvarInt = function(name, default)
        if M._convarInts[name] ~= nil then return M._convarInts[name] end
        return default
    end

    -- Event registration (client & server)
    _G.RegisterNetEvent = function(name, handler)
        M._registeredEvents[name] = handler
    end

    _G.AddEventHandler = function(name, handler)
        M._registeredEvents[name] = handler
    end

    _G.RegisterServerEvent = function(name)
        -- just marks it; handler comes via AddEventHandler
    end

    -- Client natives -------------------------------------------------------
    _G.PlayerPedId = function() return M._playerPedId end

    -- vector3 helper (simple table)
    _G.vector3 = function(x, y, z) return { x = x, y = y, z = z } end

    _G.GetEntityCoords = function(_entity)
        return M._entityCoords
    end

    _G.GetEntityForwardVector = function(_ped)
        return M._pedForward
    end

    _G.StartShapeTestRay = function() return 1 end -- handle

    _G.GetShapeTestResult = function(_handle)
        return 1, M._rayHit, { x = 0, y = 0, z = 0 }, { x = 0, y = 0, z = 0 }, M._rayEntity
    end

    _G.DoesEntityExist = function(_entity)
        return M._entityExists
    end

    _G.GetEntityModel = function(_entity)
        return M._entityModel
    end

    _G.GetStateOfClosestDoorOfType = function()
        return M._closestDoorState
    end

    _G.SetStateOfClosestDoorOfType = function(model, x, y, z, locked, _dist, _p6)
        table.insert(M._doorStates, {
            model = model,
            x = x, y = y, z = z,
            locked = locked
        })
    end

    -- Notification natives
    _G.BeginTextCommandThefeedPost = function() end
    _G.AddTextComponentSubstringPlayerName = function(text)
        table.insert(M._notificationTexts, text)
    end
    _G.EndTextCommandThefeedPostTicker = function() end

    -- Timer
    _G.GetGameTimer = function() return M._gameTimer end

    -- Commands & key mapping
    _G.RegisterCommand = function(name, handler, _restricted)
        M._registeredCommands[name] = handler
    end

    _G.RegisterKeyMapping = function(cmd, desc, inputType, key)
        table.insert(M._registeredKeyMappings, {
            command = cmd,
            description = desc,
            inputType = inputType,
            key = key
        })
    end

    -- Server event triggers
    _G.TriggerServerEvent = function(name, ...)
        table.insert(M._triggeredServerEvents, { name = name, args = { ... } })
    end

    _G.TriggerClientEvent = function(name, target, ...)
        table.insert(M._triggeredClientEvents, { name = name, target = target, args = { ... } })
    end

    -- Server natives -------------------------------------------------------
    _G.IsPlayerAceAllowed = function(src, permission)
        if M._acePermissions[tostring(src)] then
            return M._acePermissions[tostring(src)][permission] == true
        end
        return false
    end

    _G.GetPlayerIdentifiers = function(src)
        return M._playerIdentifiers[tostring(src)] or {}
    end

    -- exports table (supports exports['resource_name']:method(...))
    _G.exports = setmetatable({}, {
        __index = function(_, resource)
            return M._exports[resource]
        end
    })

    -- source global (set per-call in tests)
    _G.source = nil
end

return M
