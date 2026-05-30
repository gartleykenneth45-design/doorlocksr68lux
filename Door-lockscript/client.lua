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
        return nil
    end

    if not DoesEntityExist(entity) then
        return nil
    end

    local model = GetEntityModel(entity)
    local doorCoords = GetEntityCoords(entity)
    local doorState = GetStateOfClosestDoorOfType(model, doorCoords.x, doorCoords.y, doorCoords.z)

    if doorState == nil then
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
    local locked = currentState ~= 1

    SetStateOfClosestDoorOfType(model, coords.x, coords.y, coords.z, locked, 0.0, false)
    debugPrint(string.format("Door %s locked=%s", tostring(model), tostring(locked)))

    if locked then
        notify("Door locked.")
    else
        notify("Door unlocked.")
    end
end

RegisterNetEvent('doorlock:notify', function(message)
    notify(message)
end)

RegisterNetEvent('doorlock:performToggle', function(model, coords, currentState)
    if not model or not coords then
        notify("Unable to toggle door state.")
        return
    end

    toggleDoorState(model, coords, currentState)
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
