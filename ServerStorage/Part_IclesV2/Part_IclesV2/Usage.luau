--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Usage: sends the plugin's elapsed time to the server every USAGE_PING_INTERVAL and at shutdown.
    Each load has its own session id; the server counts time only from the session holding the
    user's lock, so a second Studio window's pings count nothing. The lock lapses after
    worker.js LOCK_TIMEOUT_MS of silence, which must stay above one ping interval.
    The server counts a session's first ping up to one interval (worker.js PING_INTERVAL_MS, kept
    equal to USAGE_PING_INTERVAL): a longer interval here loses time on each first ping.
]]

local HttpService = game:GetService("HttpService")

return function(deps)
    local Auth = deps.Auth
    local getActive = deps.getActive

    local USAGE_PING_INTERVAL = 1800 -- seconds
    -- New on each plugin load (Studio open or a toggle on), sent with every ping.
    local _sessionId = HttpService:GenerateGUID(false)
    local _thread, _lastClock = nil, nil

    local function pingUsage(deltaMs)
        if not deltaMs or deltaMs < 1 then
            return
        end
        local userId = Auth.getUserId()
        if not userId or userId <= 0 then
            return
        end
        -- Failures and rejections are ignored: a rejected session keeps pinging and takes
        -- the lock once it lapses. Auth.httpRequest retries the fallback host.
        Auth.httpRequest({
            Path = "/usage",
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json",
                ["X-Plugin-Token"] = Auth.getPluginToken()
            },
            Body = HttpService:JSONEncode({
                userId = tostring(userId),
                sessionId = _sessionId,
                deltaMs = deltaMs
            })
        })
    end

    local function flush()
        if not _lastClock then
            return
        end
        local now = os.clock()
        local deltaMs = (now - _lastClock) * 1000
        _lastClock = now
        pingUsage(deltaMs)
    end

    local function start()
        if _thread then
            return
        end
        _lastClock = os.clock()
        _thread = task.spawn(function()
            while getActive() do
                task.wait(USAGE_PING_INTERVAL)
                if not getActive() then
                    break
                end
                flush()
            end
        end)
    end

    -- Never yields: teardown calls it, and Studio stops a teardown run from
    -- plugin.Unloading at its first yield. The last ping, whose request yields, goes from
    -- its own thread after the state is cleared.
    local function stop()
        local elapsedMs = _lastClock and (os.clock() - _lastClock) * 1000
        if _thread then
            pcall(task.cancel, _thread)
            _thread = nil
        end
        _lastClock = nil
        if elapsedMs then
            task.spawn(pingUsage, elapsedMs)
        end
    end

    return { start = start, stop = stop }
end
