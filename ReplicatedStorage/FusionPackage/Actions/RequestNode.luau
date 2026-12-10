--[[
    Fires a Node request scoped by the passed Fusion scope. On scope cleanup, all scoped
    request signals are destroyed.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage.Nodes)
local scopedSignals = {} :: { [Fusion.Scope]: {} }

return function(scope: Fusion.Scope, nodeName: string, ...)
    -- Group request signals by scope, so cleanup only requires 1 task
    local requestSignals = scopedSignals[scope]
    if not requestSignals then
        requestSignals = {}
        scopedSignals[scope] = requestSignals

        table.insert(scope, function()
            local toCleanup = scopedSignals[scope]
            if not toCleanup then
                return
            end

            scopedSignals[scope] = nil
            for _, requestSignal in toCleanup do
                requestSignal:Destroy()
            end
            table.clear(toCleanup)
        end)
    end

    -- Fire node request
    local node = Nodes[nodeName]
    local requestSignal = node:Request(...)
    requestSignal:Timeout(10)
    table.insert(requestSignals, requestSignal)

    local packedResult = table.pack(requestSignal:Wait())

    -- After request handled or timed out, remove signal from list.
    local index = table.find(requestSignals, requestSignal)
    if index then
        table.remove(requestSignals, index)

        if #requestSignals <= 0 then
            scopedSignals[scope] = nil
        end
    end
    return table.unpack(packedResult)
end
