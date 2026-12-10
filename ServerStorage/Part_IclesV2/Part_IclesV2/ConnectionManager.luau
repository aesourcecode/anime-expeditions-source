--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ConnectionManager: a table of connections that disconnects the old one when a key is set again.
      Connections[key] = conn
      :remove(key), :removePrefix(prefix), :disconnectAll(), :pairs()

    Never build a key with tostring(instance) or a bare Name: an Instance's tostring is its Name, so
    two same-named instances share a key and the second disconnects the first. Use a stable key
    (type + property), a serial number, or the Instance itself as a dict key.
]]

local ConnectionManager = {}

function ConnectionManager.new()
    -- remove, removePrefix, disconnectAll, pairs and new are methods: a connection stored
    -- under one of those names is reachable only through :pairs().
    local obj = { _conns = {} }
    setmetatable(obj, {
        __newindex = function(self, key, conn)
            local conns = rawget(self, "_conns")
            local old = conns[key]
            if old and typeof(old) == "RBXScriptConnection" then
                old:Disconnect()
            end
            conns[key] = conn
        end,
        __index = function(self, key)
            if ConnectionManager[key] then
                return ConnectionManager[key]
            end
            return rawget(self, "_conns")[key]
        end,
        -- So a bare pairs(connections) walks the connections, not the empty wrapper.
        __pairs = function(self)
            return pairs(rawget(self, "_conns"))
        end
    })
    return obj
end

function ConnectionManager:remove(key)
    local conns = rawget(self, "_conns")
    local old = conns[key]
    if old and typeof(old) == "RBXScriptConnection" then
        old:Disconnect()
    end
    conns[key] = nil
end

function ConnectionManager:removePrefix(prefix)
    local conns = rawget(self, "_conns")
    local len = #prefix
    for key, conn in pairs(conns) do
        if type(key) == "string" and key:sub(1, len) == prefix then
            if typeof(conn) == "RBXScriptConnection" then
                conn:Disconnect()
            end
            conns[key] = nil
        end
    end
end

function ConnectionManager:disconnectAll()
    local conns = rawget(self, "_conns")
    for _, conn in pairs(conns) do
        if typeof(conn) == "RBXScriptConnection" then
            conn:Disconnect()
        end
    end
    rawset(self, "_conns", {})
end

function ConnectionManager:pairs()
    return pairs(rawget(self, "_conns"))
end

return ConnectionManager
