local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@game/ReplicatedStorage/Packages/Maid")
local Rules = require(ReplicatedStorage.Shared.WinterRules)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Flame = require(script.Parent.Flame)
local Zone = require(script.Parent.Zone)

--[[
Lanterns from the map's Lanterns folder. Each burns fuel and its lit radius shrinks with
it; players spend Cinders at its prompt to refuel it, or spread their Cinders over every
lit lantern (Divide). The blizzard shrinks radii and speeds up burning
(Blizzard.GetLanternModifiers).

Units get their element's Inside modifier while their center is in any lit radius, and the
Outside modifier and the WinterDark attribute otherwise.
]]

const RADIUS_STEP = 0.5
const DARK_ATTRIBUTE = "WinterDark"

local Lanterns = {}
Lanterns.__index = Lanterns

export type Lantern = {
    Id: string,
    Position: Vector3,
    Config: typeof(Rules.Lanterns),
    MinFuel: number,
    Fuel: number,
    LastFueledBy: number?,
    FuelCount: number,
    BurnRate: number,
    Radius: number,
    Flame: Flame.Class,
    Part: BasePart?
}

type UnitLight = {
    IsLit: boolean,
    Modifier: number,
    Remove: () -> ()
}

export type Class = typeof(setmetatable(
    {} :: {
        GameClass: any,
        Lanterns: { Lantern },
        ById: { [string]: Lantern },
        Units: { [any]: UnitLight },
        Maid: Maid.Class
    },
    Lanterns
))

local function getModifier(unit, isLit: boolean): number
    local light = Rules.Lanterns.Light
    local modifiers = light.Elements[unit:GetElement()] or light.Default
    return if isLit then modifiers.Inside else modifiers.Outside
end

local function applyLight(unit, modifier: number, isLit: boolean): () -> ()
    unit:SetAttribute(DARK_ATTRIBUTE, if isLit then nil else true)

    local buffs = {}
    if modifier ~= 0 then
        for stat, value in { Range = modifier, SPA = -modifier } do
            table.insert(
                buffs,
                unit:ApplyBuff(unit, {
                    Stat = stat,
                    Type = "Multiply",
                    Value = value,
                    IsDebuff = modifier < 0,
                    SourceText = if isLit then "Lantern Light" else "Darkness"
                })
            )
        end
    end

    return function()
        for _, buff in buffs do
            if buff and buff.Destroy then
                buff:Destroy()
            end
        end
        if next(unit) and not unit.IsDestroying then
            unit:SetAttribute(DARK_ATTRIBUTE, nil)
        end
    end
end

local function getRoom(lantern: Lantern): number
    local config = lantern.Config
    return math.ceil((config.MaxFuel - lantern.Fuel) / config.FuelPerUse)
end

function Lanterns.new(gameClass, folder: Instance): Class
    local self = setmetatable({
        GameClass = gameClass,
        Lanterns = {},
        ById = {},
        Units = setmetatable({}, { __mode = "k" }),
        Maid = Maid.new()
    }, Lanterns)

    for _, model in folder:GetChildren() do
        if model:IsA("Model") then
            self:AddLantern(model)
        end
    end
    for _, lantern in self.Lanterns do
        self:UpdateLantern(lantern, 0)
    end
    self:Replicate()

    self.Maid:Add(task.spawn(function()
        local timeManager = gameClass.TimeManager
        local lastTime = timeManager.Time
        while true do
            timeManager:Wait(Rules.Lanterns.TickRate)
            self:Update(timeManager.Time - lastTime)
            lastTime = timeManager.Time
        end
    end))

    return self
end

function Lanterns.AddLantern(self: Class, model: Model)
    local config = TableUtils.Merge(Rules.Lanterns, model:GetAttributes())
    -- The base, so the range ring sits on the ground
    local boxCFrame, boxSize = model:GetBoundingBox()
    local lantern: Lantern = {
        Id = model.Name,
        Position = boxCFrame.Position - Vector3.yAxis * boxSize.Y / 2,
        Config = config,
        MinFuel = if config.Permanent then config.PermanentMinFuel else 0,
        Fuel = if config.Permanent then config.PermanentStartingFuel else config.StartingFuel,
        LastFueledBy = nil,
        FuelCount = 0,
        BurnRate = config.BurnRate,
        Radius = 0,
        Flame = Flame.new(model, config.Fire),
        Part = nil
    }
    table.insert(self.Lanterns, lantern)
    self.ById[lantern.Id] = lantern

    lantern.Part = self.GameClass:AddInteractable(model, `Add Fuel ({config.CinderCost})`, "Lantern", function(player)
        self:Refuel(player, lantern)
    end)
end

function Lanterns.GetLantern(self: Class, id: string): Lantern?
    return self.ById[id]
end

function Lanterns.GetNearest(self: Class, position: Vector3): Lantern?
    local nearest, nearestDistance = nil, math.huge
    for _, lantern in self.Lanterns do
        local distance = Zone.GetFlatDistance(lantern.Position, position)
        if distance < nearestDistance then
            nearest, nearestDistance = lantern, distance
        end
    end
    return nearest
end

function Lanterns.AddFuel(self: Class, lantern: Lantern, uses: number, player: Player?)
    local config = lantern.Config
    lantern.Fuel = math.min(config.MaxFuel, lantern.Fuel + config.FuelPerUse * uses)
    if player then
        lantern.LastFueledBy = player.UserId
        lantern.FuelCount += 1
    end
    if self:UpdateLantern(lantern, 0) or player then
        self:ReplicateLantern(lantern)
    end
end

function Lanterns.Refuel(self: Class, player: Player, lantern: Lantern)
    local gameClass = self.GameClass
    if getRoom(lantern) <= 0 then
        gameClass:WarnPlayer(player, "This lantern is already full.")
        return
    end
    if not gameClass.Cinders:TrySpend(player, lantern.Config.CinderCost) then
        gameClass:WarnPlayer(player, "Not enough Cinders.")
        return
    end
    self:AddFuel(lantern, 1, player)
end

-- Equal shares of the balance; a lantern that fills early passes the rest of its share on
function Lanterns.Divide(self: Class, player: Player)
    local gameClass = self.GameClass
    local targets = {}
    for _, lantern in self.Lanterns do
        if lantern.Fuel > 0 and getRoom(lantern) > 0 then
            table.insert(targets, lantern)
        end
    end
    if #targets == 0 then
        gameClass:WarnPlayer(player, "No lit lantern needs fuel.")
        return
    end

    local budget = gameClass.Cinders:Get(player)
    local uses = {}
    local cost = 0
    for index, lantern in targets do
        local share = (budget - cost) / (#targets - index + 1)
        uses[lantern] = math.min(math.floor(share / lantern.Config.CinderCost), getRoom(lantern))
        cost += uses[lantern] * lantern.Config.CinderCost
    end

    if cost <= 0 or not gameClass.Cinders:TrySpend(player, cost) then
        gameClass:WarnPlayer(player, "Not enough Cinders.")
        return
    end
    for lantern, count in uses do
        if count > 0 then
            self:AddFuel(lantern, count, player)
        end
    end
end

function Lanterns.Update(self: Class, deltaTime: number)
    for _, lantern in self.Lanterns do
        if self:UpdateLantern(lantern, deltaTime) then
            self:ReplicateLantern(lantern)
        end
    end

    for _, gamePlayer in self.GameClass.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            if not unit:IsFarm() then
                self:UpdateUnit(unit)
            end
        end
    end
end

-- Returns whether anything replicated changed
function Lanterns.UpdateLantern(self: Class, lantern: Lantern, deltaTime: number): boolean
    local config = lantern.Config
    local blizzard = self.GameClass.Blizzard
    local burnMultiplier, rangeMultiplier = 1, 1
    if blizzard then
        burnMultiplier, rangeMultiplier = blizzard:GetLanternModifiers(lantern.Position)
    end

    local burnRate = config.BurnRate * burnMultiplier
    local oldFuel = math.ceil(lantern.Fuel)
    lantern.Fuel = math.max(lantern.MinFuel, lantern.Fuel - burnRate * deltaTime)
    local fraction = lantern.Fuel / config.MaxFuel
    lantern.Flame:Set(Flame.GetScale(fraction, config.MinFlameScale))

    local radius = math.ceil(config.MaxRadius * fraction * rangeMultiplier / RADIUS_STEP) * RADIUS_STEP
    local isChanged = radius ~= lantern.Radius or burnRate ~= lantern.BurnRate or math.ceil(lantern.Fuel) ~= oldFuel
    lantern.Radius = radius
    lantern.BurnRate = burnRate
    return isChanged
end

function Lanterns.IsLit(self: Class, position: Vector3): boolean
    for _, lantern in self.Lanterns do
        if lantern.Radius > 0 and Zone.Contains(lantern.Position, lantern.Radius, position) then
            return true
        end
    end
    return false
end

function Lanterns.UpdateUnit(self: Class, unit)
    local isLit = self:IsLit(unit:GetPosition())
    local modifier = getModifier(unit, isLit)
    local current = self.Units[unit]
    if current and current.IsLit == isLit and current.Modifier == modifier then
        return
    end

    if current then
        current.Remove()
    end
    self.Units[unit] = {
        IsLit = isLit,
        Modifier = modifier,
        Remove = applyLight(unit, modifier, isLit)
    }
end

local function getReplicaData(lantern: Lantern)
    return {
        Position = lantern.Position,
        Radius = lantern.Radius,
        Fuel = math.ceil(lantern.Fuel),
        LastFueledBy = lantern.LastFueledBy,
        FuelCount = lantern.FuelCount,
        MaxFuel = lantern.Config.MaxFuel,
        BurnRate = lantern.BurnRate,
        IsPermanent = lantern.Config.Permanent or nil
    }
end

-- The prompt's object text doubles as the decay readout
local function updatePrompt(lantern: Lantern)
    if not lantern.Part then
        return
    end
    local burn = if lantern.Fuel > lantern.MinFuel then ` -{math.round(lantern.BurnRate * 10) / 10}/s` else ""
    lantern.Part:SetAttribute("ObjectText", `Lantern {math.ceil(lantern.Fuel)}/{lantern.Config.MaxFuel}{burn}`)
end

function Lanterns.Replicate(self: Class)
    local data = {}
    for _, lantern in self.Lanterns do
        data[lantern.Id] = getReplicaData(lantern)
        updatePrompt(lantern)
    end
    self.GameClass.Replica:Set({ "Lanterns" }, data)
end

function Lanterns.ReplicateLantern(self: Class, lantern: Lantern)
    self.GameClass.Replica:Set({ "Lanterns", lantern.Id }, getReplicaData(lantern))
    updatePrompt(lantern)
end

function Lanterns.Destroy(self: Class)
    self.Maid:Destroy()

    for _, light in self.Units do
        light.Remove()
    end
    if not self.GameClass.Replica.Destroyed then
        self.GameClass.Replica:Set({ "Lanterns" }, nil)
    end

    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Lanterns
