local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local CaptiveIce = require("@self/CaptiveIce")
local CinderSpend = require("@self/CinderSpend")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Rules = require(ReplicatedStorage.Shared.WinterRules)
local Utils = require(ReplicatedStorage.Shared.Utils)

local FusionPackage = ReplicatedStorage.FusionPackage
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)

local Components = {
    ZoneIndicator = require(FusionPackage.Components.Game.ZoneIndicator)
}

const FROZEN_ATTRIBUTE = "WinterFrozen"

local Effect = {}
Effect.__index = Effect

type Scope = typeof(Fusion.scoped(Fusion, State, Components))

type Class = typeof(setmetatable(
    {} :: {
        Parameters: {}?,
        Maid: Maid.Class
    },
    Effect
))

-- Holds the unit's animations still, as frozen enemies do
-- (ClientEnemyEffects.FrozenEffect)
local function freezeAnimations(unitModel: Model): () -> ()
    local animator = Utils:FindAnimator(unitModel)
    if not animator then
        return function() end
    end

    local savedSpeeds = {}
    local function hold()
        for _, track in animator:GetPlayingAnimationTracks() do
            if savedSpeeds[track] == nil or track.Speed ~= 0 then
                savedSpeeds[track] = track.Speed
            end
            track:AdjustSpeed(0)
        end
    end

    hold()
    local connection = RunService.PreAnimation:Connect(hold)

    return function()
        connection:Disconnect()
        for track, speed in savedSpeeds do
            if track.IsPlaying then
                track:AdjustSpeed(speed)
            end
        end
    end
end

-- Invisible parts the storm's emitters fill
local function makeHost(name: string, parent: Instance): BasePart
    local part = Instance.new("Part")
    part.Name = name
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Transparency = 1
    part.Parent = parent
    return part
end

-- Rate is set per phase by ShowBlizzard
local function makeEmitter(preset: { [string]: any }, parent: BasePart): ParticleEmitter
    local emitter = Instance.new("ParticleEmitter")
    for property, value in preset do
        if property ~= "Rate" then
            (emitter :: any)[property] = value
        end
    end
    emitter.EmissionDirection = Enum.NormalId.Front
    emitter.Parent = parent
    return emitter
end

function Effect.new(params: {}?): Class
    local self = setmetatable({
        Parameters = params or {},
        Maid = Maid.new()
    }, Effect)

    self.Maid.OnUnitLoaded = Nodes.CLIENT_UNIT_MODEL_LOADED:Connect(function(
        unitModel: Model,
        replica: ReplicaClient.Replica
    )
        local unitMaid = Maid.new()
        replica.Maid:Add(unitMaid)

        local function update()
            if not replica.Data.Attributes[FROZEN_ATTRIBUTE] then
                unitMaid.Thaw = nil
                unitMaid.Ice = nil
            elseif not unitMaid.Thaw then
                unitMaid.Thaw = freezeAnimations(unitModel)
                unitMaid.Ice = CaptiveIce.Encase(unitModel)
            end
        end

        unitMaid:Add(replica:OnSet({ "Attributes", FROZEN_ATTRIBUTE }, update))
        update()
    end)

    -- Captives and the Captain stay in their ice until it breaks
    self.Maid.OnEnemyLoaded = Nodes.CLIENT_ENEMY_MODEL_LOADED:Connect(function(
        enemyModel: Model,
        replica: ReplicaClient.Replica
    )
        if not table.find(replica.Data.Tags or {}, Rules.CaptiveTag) then
            return
        end

        local iceMaid = Maid.new()
        replica.Maid:Add(iceMaid)
        iceMaid:Add(CaptiveIce.Encase(enemyModel))
        iceMaid:Add(replica:OnSet({ "Health" }, function()
            if (replica.Data.Health or 0) <= 0 then
                iceMaid:Destroy()
            end
        end))
        iceMaid:Add(enemyModel.Destroying:Connect(function()
            iceMaid:Destroy()
        end))
    end)

    self.Maid:Add(task.spawn(function()
        self:Show()
    end))

    return self
end

function Effect.Show(self: Class)
    local gameReplica = Nodes.GET_GAME_REPLICA:InvokeSelf()
    while not gameReplica do
        task.wait(0.25)
        gameReplica = Nodes.GET_GAME_REPLICA:InvokeSelf()
    end

    local scope = Fusion.scoped(Fusion, State, Components)
    self.Maid:Add(function()
        scope:doCleanup()
    end)

    self:ShowBlizzard(scope, gameReplica)
    self:ShowLanterns(scope, gameReplica)
    self:ShowShrine(gameReplica)
    self.Maid.CinderSpend = CinderSpend.Start(gameReplica)
end

-- The server moves it ten times a second. During the warning it waits just off the map at
-- a lower rate, with a line on the ground where it will come in
function Effect.ShowBlizzard(self: Class, scope: Scope, gameReplica: ReplicaClient.Replica)
    local look = Rules.Blizzard.Look

    local storm = Instance.new("Model")
    storm.Name = "WinterBlizzard"
    local band = makeHost("Band", storm)
    local front = makeHost("Front", storm)
    local edge = makeHost("Edge", storm)
    edge.Material = Enum.Material.Neon
    local emitters = {
        [makeEmitter(look.Snow, band)] = look.Snow,
        [makeEmitter(look.Mist, band)] = look.Mist,
        [makeEmitter(look.Wall, front)] = look.Wall
    }
    self.Maid:Add(storm)

    local goal = scope:Value(Vector3.zero)
    local position = scope:Spring(goal, 20, 1)
    local target = nil
    local phase = nil
    local function sync()
        local data = gameReplica.Data.Blizzard
        if not data or not data.Position then
            phase = data and data.Phase
            storm.Parent = nil
            return
        end

        -- A new phase starts somewhere else: jump there instead of sliding across the map
        goal:set(data.Position)
        if data.Phase ~= phase then
            position:setPosition(data.Position)
            phase = data.Phase
        end
        target = data
        local isWarning = data.Phase == "Warning"
        band.Size = Vector3.new(data.Length, data.Height, data.Width)
        front.Size = Vector3.new(data.Length, data.Height, look.WallDepth)
        edge.Size = Vector3.new(data.Length, 1, look.EdgeWidth)
        edge.Color = data.Color
        edge.Transparency = if isWarning then look.EdgeTransparency else 1
        for emitter, preset in emitters do
            local rate = preset.Rate * (if isWarning then look.WarningRateScale else 1)
            emitter.Rate = if emitter.Parent == band then rate * data.Width / data.Length else rate
        end
        storm.Parent = workspace
    end
    self.Maid:Add(gameReplica:OnSet({ "Blizzard" }, sync))
    self.Maid:Add(gameReplica:OnSet({ "Blizzard", "Position" }, function()
        local data = gameReplica.Data.Blizzard
        if data and data.Position then
            goal:set(data.Position)
        end
    end))
    sync()

    scope:Observer(position):onBind(function()
        if target and target.Heading then
            local ground = CFrame.lookAlong(Fusion.peek(position), target.Heading)
            band.CFrame = ground + Vector3.yAxis * target.Height / 2
            front.CFrame = band.CFrame * CFrame.new(0, 0, -target.Width / 2)
            edge.CFrame = ground * CFrame.new(0, 0.5, -target.Width / 2)
        end
    end)
end

function Effect.ShowLanterns(self: Class, scope: Scope, gameReplica: ReplicaClient.Replica)
    local lanterns = scope:Value(gameReplica.Data.Lanterns or {})
    self.Maid:Add(gameReplica:OnChange(function(_, path)
        if path[1] == "Lanterns" then
            lanterns:set(table.clone(gameReplica.Data.Lanterns or {}))
        end
    end))

    local rings = scope:ForKeys(lanterns, function(use, scope: typeof(scope), id: string)
        local radius = scope:Computed(function(use)
            local lantern = use(lanterns)[id]
            return lantern and lantern.Radius or 0
        end)

        return scope:ZoneIndicator({
            Name = `WinterLantern{id}`,
            CFrame = CFrame.new(Fusion.peek(lanterns)[id].Position),
            Size = scope:Spring(radius, 20, 1),
            Color = Rules.Lanterns.Color
        })
    end)
    scope:Observer(rings):onChange(function() end)
end

function Effect.ShowShrine(self: Class, gameReplica: ReplicaClient.Replica)
    local config = Rules.Shrine
    local beam = nil
    local savedLighting = nil

    local function sync()
        local data = gameReplica.Data.Shrine
        if data and data.IsLit and not beam then
            beam = Instance.new("Part")
            beam.Name = "WinterShrineBeam"
            beam.Shape = Enum.PartType.Cylinder
            beam.Anchored = true
            beam.CanCollide = false
            beam.CanQuery = false
            beam.CanTouch = false
            beam.CastShadow = false
            beam.Material = Enum.Material.Neon
            beam.Color = config.BeamColor
            beam.Transparency = 0.3
            beam.Size = Vector3.new(config.BeamHeight, config.BeamWidth, config.BeamWidth)
            beam.CFrame = CFrame.new(data.Position + Vector3.yAxis * config.BeamHeight / 2)
                * CFrame.Angles(0, 0, math.pi / 2)
            local light = Instance.new("PointLight")
            light.Color = config.BeamColor
            light.Range = 60
            light.Brightness = 3
            light.Parent = beam
            beam.Parent = workspace
        elseif not (data and data.IsLit) and beam then
            beam:Destroy()
            beam = nil
        end

        if data and data.IsCleared and not savedLighting then
            savedLighting = {}
            for property in config.ClearLighting do
                savedLighting[property] = Lighting[property]
            end
            TweenService:Create(Lighting, TweenInfo.new(config.ClearTweenTime), config.ClearLighting):Play()
        end
    end
    self.Maid:Add(gameReplica:OnSet({ "Shrine" }, sync))
    sync()

    self.Maid:Add(function()
        if beam then
            beam:Destroy()
        end
        if savedLighting then
            for property, value in savedLighting do
                Lighting[property] = value
            end
        end
    end)
end

function Effect.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Effect
