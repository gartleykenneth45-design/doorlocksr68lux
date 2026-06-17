-- Unit tests for server.lua
-- Covers: hasRequiredRole (ace perms, discord_perms export, identifier lookup)
--         doorlock:requestToggle event handler

local mock = require("tests.fivem_mock")

-- Helper: load server module fresh and return the registered event handlers
local function loadServer()
    _G.Config = nil
    dofile("config.lua")
    dofile("server.lua")
end

describe("server.lua", function()
    before_each(function()
        mock.reset()
        mock.install()
        loadServer()
    end)

    -- hasRequiredRole is local, so we test it indirectly through the
    -- doorlock:requestToggle event handler.

    describe("doorlock:requestToggle", function()
        local handler

        before_each(function()
            handler = mock._registeredEvents["doorlock:requestToggle"]
            assert.is_function(handler)
        end)

        -- Helper to invoke the handler with a specific source
        local function invoke(src, model, coords, state)
            _G.source = src
            handler(model, coords, state)
        end

        -- ----------------------------------------------------------------
        -- Permission denied paths
        -- ----------------------------------------------------------------

        it("denies access when player has no permissions", function()
            invoke(1, 12345, { x = 1, y = 2, z = 3 }, 0)

            assert.are.equal(1, #mock._triggeredClientEvents)
            local ev = mock._triggeredClientEvents[1]
            assert.are.equal("doorlock:notify", ev.name)
            assert.are.equal(1, ev.target)
            assert.is_truthy(string.find(ev.args[1], "Discord role"))
        end)

        -- ----------------------------------------------------------------
        -- Ace permission path
        -- ----------------------------------------------------------------

        it("allows access when player has ace permission", function()
            mock._acePermissions["2"] = { ["doorlock.unlock"] = true }

            invoke(2, 99999, { x = 10, y = 20, z = 30 }, 1)

            assert.are.equal(1, #mock._triggeredClientEvents)
            local ev = mock._triggeredClientEvents[1]
            assert.are.equal("doorlock:performToggle", ev.name)
            assert.are.equal(2, ev.target)
        end)

        -- ----------------------------------------------------------------
        -- discord_perms export path (source-based)
        -- ----------------------------------------------------------------

        it("allows access via discord_perms hasRole by source", function()
            mock._exports["discord_perms"] = {
                hasRole = function(_self, src, role)
                    return src == 3 and role == "Door Access"
                end
            }

            invoke(3, 11111, { x = 0, y = 0, z = 0 }, 0)

            assert.are.equal(1, #mock._triggeredClientEvents)
            assert.are.equal("doorlock:performToggle", mock._triggeredClientEvents[1].name)
        end)

        -- ----------------------------------------------------------------
        -- discord_perms export path (discord identifier fallback)
        -- ----------------------------------------------------------------

        it("allows access via discord_perms hasRole by discord identifier", function()
            mock._playerIdentifiers["4"] = { "license:abc", "discord:12345" }
            mock._exports["discord_perms"] = {
                hasRole = function(_self, srcOrId, role)
                    -- Only accept the discord identifier, not the raw source
                    return srcOrId == "discord:12345" and role == "Door Access"
                end
            }

            invoke(4, 22222, { x = 5, y = 5, z = 5 }, 1)

            assert.are.equal(1, #mock._triggeredClientEvents)
            assert.are.equal("doorlock:performToggle", mock._triggeredClientEvents[1].name)
        end)

        -- ----------------------------------------------------------------
        -- discord_perms errors are handled gracefully
        -- ----------------------------------------------------------------

        it("does not crash when discord_perms export throws", function()
            mock._exports["discord_perms"] = {
                hasRole = function()
                    error("resource not started")
                end
            }

            invoke(5, 33333, { x = 0, y = 0, z = 0 }, 0)

            -- Should deny access gracefully
            assert.are.equal(1, #mock._triggeredClientEvents)
            assert.are.equal("doorlock:notify", mock._triggeredClientEvents[1].name)
        end)

        -- ----------------------------------------------------------------
        -- No discord identifier in player identifiers
        -- ----------------------------------------------------------------

        it("denies when player has no discord identifier and no ace", function()
            mock._playerIdentifiers["6"] = { "license:xyz", "steam:999" }
            mock._exports["discord_perms"] = {
                hasRole = function(_self, src, _role)
                    -- Only returns true for a discord identifier
                    if type(src) == "string" and string.sub(src, 1, 8) == "discord:" then
                        return true
                    end
                    return false
                end
            }

            invoke(6, 44444, { x = 0, y = 0, z = 0 }, 0)

            assert.are.equal(1, #mock._triggeredClientEvents)
            assert.are.equal("doorlock:notify", mock._triggeredClientEvents[1].name)
        end)

        -- ----------------------------------------------------------------
        -- Missing model / coords validation
        -- ----------------------------------------------------------------

        it("notifies when model is nil even if player has permission", function()
            mock._acePermissions["7"] = { ["doorlock.unlock"] = true }

            invoke(7, nil, { x = 0, y = 0, z = 0 }, 0)

            assert.are.equal(1, #mock._triggeredClientEvents)
            local ev = mock._triggeredClientEvents[1]
            assert.are.equal("doorlock:notify", ev.name)
            assert.is_truthy(string.find(ev.args[1], "missing"))
        end)

        it("notifies when coords is nil even if player has permission", function()
            mock._acePermissions["8"] = { ["doorlock.unlock"] = true }

            invoke(8, 55555, nil, 0)

            assert.are.equal(1, #mock._triggeredClientEvents)
            local ev = mock._triggeredClientEvents[1]
            assert.are.equal("doorlock:notify", ev.name)
            assert.is_truthy(string.find(ev.args[1], "missing"))
        end)

        -- ----------------------------------------------------------------
        -- Happy path: authorized toggle passes data through
        -- ----------------------------------------------------------------

        it("forwards model, coords, and currentState on authorized toggle", function()
            mock._acePermissions["9"] = { ["doorlock.unlock"] = true }
            local coords = { x = 100, y = 200, z = 300 }

            invoke(9, 77777, coords, 1)

            assert.are.equal(1, #mock._triggeredClientEvents)
            local ev = mock._triggeredClientEvents[1]
            assert.are.equal("doorlock:performToggle", ev.name)
            assert.are.equal(9, ev.target)
            assert.are.equal(77777, ev.args[1])
            assert.are.same(coords, ev.args[2])
            assert.are.equal(1, ev.args[3])
        end)
    end)
end)
