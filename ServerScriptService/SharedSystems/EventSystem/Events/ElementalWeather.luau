local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local EventClass = require("../EventClass")
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local ElementalWeather = {}
ElementalWeather.__index = ElementalWeather

type ElementalWeather = typeof(setmetatable({} :: {}, ElementalWeather))
export type Class = ElementalWeather & EventClass.Class

function ElementalWeather.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, ElementalWeather) :: Class
    setmetatable(ElementalWeather, EventClass)

    return self
end

function ElementalWeather.GetElement(self: Class): string
    return self.EventInfo.Element
end

function ElementalWeather.GetMultiplier(self: Class): number
    return self.EventInfo.Multiplier
end

function ElementalWeather.OnStart(self: Class)
    EventClass.OnStart(self)

    for _, activeGame in Nodes.GET_ACTIVE_GAMES:InvokeSelf() do
        self:AddWeaknessToGame(activeGame)
    end
    self.ActiveMaid:GiveTask(Nodes.GAME_STARTED:Connect(function(newGame: GameClass.Class)
        self:AddWeaknessToGame(newGame)
    end))
end

function ElementalWeather.AddWeaknessToGame(self: Class, targetGame: GameClass.Class)
    local gamemode = targetGame:GetGamemode()
    if not gamemode or self.EventInfo.DisabledGamemodes[gamemode] then
        return
    end

    self.ActiveMaid:GiveTask(targetGame.EnemyAdded:Connect(function(enemy: EnemyClass.Class)
        local weaknessPercentage = self:GetMultiplier()
        local element = self:GetElement()
        enemy:AddResistance(element, -weaknessPercentage)
    end))
end

function ElementalWeather.GetRandomElement(self: Class): string
    local startTime = self:GetStartTime() or 0
    local seed = startTime + 12345
    return Information.Elements:GetRandomElement(nil, { "Farm", "Neutral" }, seed)
end

function ElementalWeather.UpdateInfo(self: Class)
    local configInfo = EventClass.UpdateInfo(self)
    local element = configInfo.Element or self:GetRandomElement()
    local elementInfo = Information.Elements.ElementData[element]

    self.Replica:SetValues({ "Info" }, {
        Element = element,
        Gradient = elementInfo.Gradient
    })
    self.EventInfo = TableUtils.Merge(self.EventInfo, {
        Element = element,
        Gradient = elementInfo.Gradient
    })
end

return ElementalWeather
