-- Unit tests for client.lua
-- Covers: debugPrint, notify, getClosestDoor, toggleDoorState,
--         doorlock:notify event, doorlock:performToggle event,
--         doorlock:toggle command, RegisterKeyMapping, cooldown logic

local mock = require("tests.fivem_mock")

-- Load client fresh (re-runs top-level code including RegisterCommand / RegisterKeyMapping)
local function loadClient()
    _G.Config = nil
    dofile("config.lua")
    dofile("client.lua")
end

describe("client.lua", function()
    before_each(function()
        mock.reset()
        mock.install()
        loadClient()
    end)

    -- ====================================================================
    -- RegisterKeyMapping
    -- ====================================================================

    describe("RegisterKeyMapping", function()
        it("registers the doorlock:toggle command with the configured keybind", function()
            assert.is_true(#mock._registeredKeyMappings > 0)
            local km = mock._registeredKeyMappings[1]
            assert.are.equal("doorlock:toggle", km.command)
            assert.are.equal("keyboard", km.inputType)
            assert.are.equal(Config.Keybind, km.key)
        end)
    end)

    -- ====================================================================
    -- doorlock:notify event
    -- ====================================================================

    describe("doorlock:notify event", function()
        it("shows a notification with the given message", function()
            local handler = mock._registeredEvents["doorlock:notify"]
            assert.is_function(handler)

            handler("Test message")

            assert.are.equal(1, #mock._notificationTexts)
            assert.is_truthy(string.find(mock._notificationTexts[1], "Test message"))
        end)

        it("prepends the configured notification prefix", function()
            local handler = mock._registeredEvents["doorlock:notify"]
            handler("hello")

            assert.is_truthy(string.find(mock._notificationTexts[1], "%[Door Lock%]"))
        end)
    end)

    -- ====================================================================
    -- doorlock:performToggle event
    -- ====================================================================

    describe("doorlock:performToggle event", function()
        local handler

        before_each(function()
            handler = mock._registeredEvents["doorlock:performToggle"]
            assert.is_function(handler)
        end)

        it("calls SetStateOfClosestDoorOfType when given valid data", function()
            handler(12345, { x = 1, y = 2, z = 3 }, 0)

            assert.are.equal(1, #mock._doorStates)
        end)

        it("locks the door when currentState is not 1 (unlocked → locked)", function()
            handler(12345, { x = 1, y = 2, z = 3 }, 0)

            assert.is_true(mock._doorStates[1].locked)
            -- notification should say "locked"
            assert.is_truthy(string.find(mock._notificationTexts[1], "locked"))
        end)

        it("unlocks the door when currentState is 1 (locked → unlocked)", function()
            handler(12345, { x = 1, y = 2, z = 3 }, 1)

            assert.is_false(mock._doorStates[1].locked)
            assert.is_truthy(string.find(mock._notificationTexts[1], "unlocked"))
        end)

        it("notifies when model is nil", function()
            handler(nil, { x = 0, y = 0, z = 0 }, 0)

            assert.are.equal(0, #mock._doorStates)
            assert.is_truthy(string.find(mock._notificationTexts[1], "Unable"))
        end)

        it("notifies when coords is nil", function()
            handler(12345, nil, 0)

            assert.are.equal(0, #mock._doorStates)
            assert.is_truthy(string.find(mock._notificationTexts[1], "Unable"))
        end)
    end)

    -- ====================================================================
    -- doorlock:toggle command
    -- ====================================================================

    describe("doorlock:toggle command", function()
        local handler

        before_each(function()
            handler = mock._registeredCommands["doorlock:toggle"]
            assert.is_function(handler)
        end)

        -- ----------------------------------------------------------------
        -- No door found
        -- ----------------------------------------------------------------

        it("notifies when no door is found (ray miss)", function()
            mock._rayHit = false
            mock._rayEntity = 0
            mock._gameTimer = 5000

            handler()

            assert.are.equal(1, #mock._notificationTexts)
            assert.is_truthy(string.find(mock._notificationTexts[1], "No lockable door"))
            assert.are.equal(0, #mock._triggeredServerEvents)
        end)

        -- ----------------------------------------------------------------
        -- Door found – triggers server event
        -- ----------------------------------------------------------------

        it("triggers doorlock:requestToggle when a valid door is found", function()
            mock._rayHit = true
            mock._rayEntity = 42
            mock._entityExists = true
            mock._entityModel = 99999
            mock._entityCoords = { x = 10, y = 20, z = 30 }
            mock._closestDoorState = 0
            mock._gameTimer = 5000

            -- Override GetEntityCoords to differentiate ped vs entity coords
            local callCount = 0
            _G.GetEntityCoords = function(_entity)
                callCount = callCount + 1
                if callCount == 1 then
                    -- ped coords (first call)
                    return { x = 0, y = 0, z = 0 }
                else
                    -- door entity coords
                    return { x = 10, y = 20, z = 30 }
                end
            end

            handler()

            assert.are.equal(1, #mock._triggeredServerEvents)
            local ev = mock._triggeredServerEvents[1]
            assert.are.equal("doorlock:requestToggle", ev.name)
            assert.are.equal(99999, ev.args[1])
        end)

        -- ----------------------------------------------------------------
        -- Entity does not exist
        -- ----------------------------------------------------------------

        it("notifies when hit entity does not exist", function()
            mock._rayHit = true
            mock._rayEntity = 42
            mock._entityExists = false
            mock._gameTimer = 5000

            handler()

            assert.is_truthy(string.find(mock._notificationTexts[1], "No lockable door"))
        end)

        -- ----------------------------------------------------------------
        -- Cooldown
        -- ----------------------------------------------------------------

        it("respects the cooldown between toggles", function()
            mock._rayHit = true
            mock._rayEntity = 42
            mock._entityExists = true
            mock._entityModel = 11111
            mock._entityCoords = { x = 0, y = 0, z = 0 }
            mock._closestDoorState = 0

            -- First call at timer=0
            mock._gameTimer = 0
            handler()
            assert.are.equal(1, #mock._triggeredServerEvents)

            -- Second call during cooldown (timer < lastToggleTime)
            mock._gameTimer = 500
            handler()
            -- Should still be 1, second call was ignored
            assert.are.equal(1, #mock._triggeredServerEvents)
        end)

        it("allows toggle after cooldown expires", function()
            mock._rayHit = true
            mock._rayEntity = 42
            mock._entityExists = true
            mock._entityModel = 11111
            mock._entityCoords = { x = 0, y = 0, z = 0 }
            mock._closestDoorState = 0

            -- First call at timer=0
            mock._gameTimer = 0
            handler()
            assert.are.equal(1, #mock._triggeredServerEvents)

            -- After cooldown (Config.DoorToggleCooldown = 1000)
            mock._gameTimer = 2000
            handler()
            assert.are.equal(2, #mock._triggeredServerEvents)
        end)

        -- ----------------------------------------------------------------
        -- Door state is nil (not a lockable door)
        -- ----------------------------------------------------------------

        it("notifies when GetStateOfClosestDoorOfType returns nil", function()
            mock._rayHit = true
            mock._rayEntity = 42
            mock._entityExists = true
            mock._entityModel = 55555
            mock._closestDoorState = nil
            mock._gameTimer = 5000

            handler()

            assert.is_truthy(string.find(mock._notificationTexts[1], "No lockable door"))
        end)
    end)

    -- ====================================================================
    -- debugPrint (indirectly via Config.Debug)
    -- ====================================================================

    describe("debug output", function()
        it("does not crash when debug is enabled and a toggle occurs", function()
            -- Reload with debug on
            mock.reset()
            mock.install()
            _G.Config = nil
            dofile("config.lua")
            Config.Debug = true
            dofile("client.lua")

            local handler = mock._registeredEvents["doorlock:performToggle"]
            assert.has_no.errors(function()
                handler(12345, { x = 0, y = 0, z = 0 }, 0)
            end)
        end)
    end)

    -- ====================================================================
    -- notify with non-string input
    -- ====================================================================

    describe("notify edge cases", function()
        it("handles numeric input by converting to string", function()
            local handler = mock._registeredEvents["doorlock:notify"]
            assert.has_no.errors(function()
                handler(42)
            end)
            assert.are.equal(1, #mock._notificationTexts)
        end)

        it("handles nil input by converting to string", function()
            local handler = mock._registeredEvents["doorlock:notify"]
            assert.has_no.errors(function()
                handler(nil)
            end)
            assert.are.equal(1, #mock._notificationTexts)
        end)
    end)
end)
