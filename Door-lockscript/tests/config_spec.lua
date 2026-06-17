-- Unit tests for config.lua

local mock = require("tests.fivem_mock")

describe("config.lua", function()
    before_each(function()
        mock.reset()
        mock.install()
        -- Clear any previous Config
        _G.Config = nil
        dofile("config.lua")
    end)

    it("creates a Config table", function()
        assert.is_table(Config)
    end)

    describe("RequiredDiscordRoles", function()
        it("is a non-empty table", function()
            assert.is_table(Config.RequiredDiscordRoles)
            assert.is_true(#Config.RequiredDiscordRoles > 0)
        end)

        it("contains only string entries", function()
            for _, role in ipairs(Config.RequiredDiscordRoles) do
                assert.is_string(role)
            end
        end)
    end)

    describe("Keybind", function()
        it("is a string", function()
            assert.is_string(Config.Keybind)
        end)

        it("defaults to E", function()
            assert.are.equal("E", Config.Keybind)
        end)
    end)

    describe("MaxDoorDistance", function()
        it("is a positive number", function()
            assert.is_number(Config.MaxDoorDistance)
            assert.is_true(Config.MaxDoorDistance > 0)
        end)

        it("defaults to 3.5", function()
            assert.are.equal(3.5, Config.MaxDoorDistance)
        end)
    end)

    describe("DoorToggleCooldown", function()
        it("is a positive number", function()
            assert.is_number(Config.DoorToggleCooldown)
            assert.is_true(Config.DoorToggleCooldown > 0)
        end)

        it("defaults to 1000 ms", function()
            assert.are.equal(1000, Config.DoorToggleCooldown)
        end)
    end)

    describe("NotificationPrefix", function()
        it("is a string", function()
            assert.is_string(Config.NotificationPrefix)
        end)

        it("defaults to [Door Lock] with trailing space", function()
            assert.are.equal("[Door Lock] ", Config.NotificationPrefix)
        end)
    end)

    describe("Debug", function()
        it("is a boolean", function()
            assert.is_boolean(Config.Debug)
        end)

        it("defaults to false", function()
            assert.is_false(Config.Debug)
        end)
    end)
end)
