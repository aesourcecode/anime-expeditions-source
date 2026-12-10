--[[

ConfigProvider

Stands in for ConfigService on the server. A published place receives the real config
snapshot. An unpublished Studio place receives a fixed snapshot of its config cache, one
module per key built in from local files, which never changes while the server runs.

--]]

const ConfigService = game:GetService("ConfigService")
const RunService = game:GetService("RunService")
const ServerStorage = game:GetService("ServerStorage")
assert(RunService:IsServer(), "Config snapshots are only available on the server.")

const t = require("@game/ReplicatedStorage/Packages/t")

export type Snapshot = {
    GetValue: (self: any, key: string) -> any,
    GetValueChangedSignal: (self: any, key: string) -> RBXScriptSignal,
    Refresh: (self: any) -> (),
    UpdateAvailable: RBXScriptSignal
}

const ConfigProvider = {}
local localSnapshot: Snapshot? = nil

const function loadCachedValues(): { [string]: any }
    const folder = ServerStorage:FindFirstChild("ConfigCache")
    const values = {}
    if not folder then
        return values
    end
    for _, child in folder:GetChildren() do
        if child:IsA("ModuleScript") then
            values[child.Name] = require(child)
        end
    end
    return values
end

const function fixedSnapshot(values: { [string]: any }): Snapshot
    assert(t.map(t.string, t.any)(values))
    const neverFires = Instance.new("BindableEvent").Event
    return {
        GetValue = function(_self, key: string): any
            assert(t.string(key))
            return values[key]
        end,
        GetValueChangedSignal = function(_self, key: string): RBXScriptSignal
            assert(t.string(key))
            return neverFires
        end,
        Refresh = function(_self) end,
        UpdateAvailable = neverFires
    }
end

function ConfigProvider.getConfigAsync(): Snapshot
    if RunService:IsStudio() and game.PlaceId == 0 then
        if not localSnapshot then
            localSnapshot = fixedSnapshot(loadCachedValues())
        end
        return localSnapshot :: Snapshot
    end

    const success, config = pcall(function()
        return ConfigService:GetConfigAsync()
    end)

    if not success then
        warn(config)
    end

    if config.Error == Enum.ConfigSnapshotErrorState.LoadFailed then
        repeat
            config.UpdateAvailable:Wait()
            config:Refresh()
        until config.Error ~= Enum.ConfigSnapshotErrorState.LoadFailed
    end
    return config :: any
end

return ConfigProvider
