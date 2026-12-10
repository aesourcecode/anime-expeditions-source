local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

local function getSettingValue(setting: string): any
    local dataValue = Nodes.GET_DATA_VALUE:InvokeSelf({ "Settings", setting })
    if dataValue == nil then
        dataValue = Information.Settings.Default[setting]
    end
    return dataValue
end

-- Only runs callback when setting changed
local function connectSetting(setting: string, callback: (newValue: any) -> ())
    local replica: ReplicaClient.Replica = Nodes.GET_PLAYER_REPLICA:InvokeSelf()

    return replica:OnChange(function(action: "Set" | "SetValues" | "TableInsert" | "TableRemove", path: { string })
        if path[1] == "Settings" and path[2] == setting then
            callback(getSettingValue(setting))
        end
    end)
end

-- Runs callback when initially connected as well
local function bindSetting(setting: string, callback: (newValue: any) -> ())
    callback(getSettingValue(setting))

    return connectSetting(setting, callback)
end

local function setSettingClient(setting: string, value: any)
    local playerData = peek(Dependencies.PlayerData)
    playerData.Settings[setting] = value
    Dependencies.PlayerData:set(playerData)
end

-- // Nodes
Nodes.GET_SETTING_VALUE:Connect(getSettingValue)
Nodes.CONNECT_SETTING:Connect(connectSetting)
Nodes.BIND_SETTING:Connect(bindSetting)
