local lastToggleTime = 0

local function debugPrint(message)
    if Config.Debug then
        print("[door-lock] " .. tostring(message))
    end
end

local function notify(text)
    if type(text) ~= "string" then
        text = tostring(text)
    end

    BeginTextCommandThefeedPost("STRING")
    AddTextComponentSubstringPlayerName(Config.NotificationPrefix .. text)
    EndTextCommandThefeedPostTicker(false, true)
end

local function getClosestDoor()
    local ped = PlayerPedId()
    if not ped or ped == 0 then
        debugPrint("ERROR: Failed to get player ped.")
        return nil
    end

    local pedCoords = GetEntityCoords(ped)
    local forward = GetEntityForwardVector(ped)
    local target = vector3(
        pedCoords.x + forward.x * Config.MaxDoorDistance,
        pedCoords.y + forward.y * Config.MaxDoorDistance,
        pedCoords.z + forward.z * Config.MaxDoorDistance
    )

    local rayHandle = StartShapeTestRay(pedCoords.x, pedCoords.y, pedCoords.z, target.x, target.y, target.z, -1, ped, 0)
    local _, hit, _, _, entity = GetShapeTestResult(rayHandle)

    if not hit or not entity or entity == 0 then
        debugPrint("No entity hit by raycast.")
        return nil
    end

    if not DoesEntityExist(entity) then
        debugPrint("Raycast hit entity " .. tostring(entity) .. " but it no longer exists.")
        return nil
    end

    local model = GetEntityModel(entity)
    if not model or model == 0 then
        debugPrint("Entity " .. tostring(entity) .. " has no valid model.")
        return nil
    end

    local doorCoords = GetEntityCoords(entity)
    local doorState = GetStateOfClosestDoorOfType(model, doorCoords.x, doorCoords.y, doorCoords.z)

    if doorState == nil then
        debugPrint("Entity model " .. tostring(model) .. " is not a registered door in the door system.")
        return nil
    end

    return {
        entity = entity,
        model = model,
        coords = doorCoords,
        state = doorState
    }
end

local function toggleDoorState(model, coords, currentState)
    if currentState == nil then
        debugPrint("ERROR: toggleDoorState called with nil currentState for model " .. tostring(model))
        notify("Unable to toggle door: unknown state.")
        return false
    end

    local locked = currentState ~= 1

    SetStateOfClosestDoorOfType(model, coords.x, coords.y, coords.z, locked, 0.0, false)

    -- Verify the state actually changed
    local newState = GetStateOfClosestDoorOfType(model, coords.x, coords.y, coords.z)
    if newState == nil then
        debugPrint("WARNING: Could not verify door state after toggle for model " .. tostring(model))
    else
        local newLocked = newState ~= 1
        if newLocked ~= locked then
            debugPrint("WARNING: Door state did not change as expected for model " .. tostring(model) .. ". Expected locked=" .. tostring(locked) .. " but got locked=" .. tostring(newLocked))
        end
    end

    debugPrint(string.format("Door %s locked=%s", tostring(model), tostring(locked)))

    if locked then
        notify("Door locked.")
    else
        notify("Door unlocked.")
    end

    return true
end

RegisterNetEvent('doorlock:notify', function(message)
    notify(message)
end)

RegisterNetEvent('doorlock:performToggle', function(model, coords, currentState)
    if not model or not coords then
        debugPrint("ERROR: doorlock:performToggle received invalid data (model=" .. tostring(model) .. ", coords=" .. tostring(coords) .. ")")
        notify("Unable to toggle door state.")
        return
    end

    if currentState == nil then
        debugPrint("ERROR: doorlock:performToggle received nil currentState for model " .. tostring(model))
        notify("Unable to toggle door: unknown state.")
        return
    end

    local success = toggleDoorState(model, coords, currentState)
    if not success then
        debugPrint("ERROR: toggleDoorState returned failure for model " .. tostring(model))
    end
end)

RegisterCommand('doorlock:toggle', function()
    if GetGameTimer() < lastToggleTime then
        return
    end

    lastToggleTime = GetGameTimer() + Config.DoorToggleCooldown

    local door = getClosestDoor()
    if not door then
        notify("No lockable door found in front of you.")
        return
    end

    TriggerServerEvent('doorlock:requestToggle', door.model, door.coords, door.state)
end, false)

RegisterKeyMapping('doorlock:toggle', 'Toggle nearest door lock', 'keyboard', Config.Keybind)
