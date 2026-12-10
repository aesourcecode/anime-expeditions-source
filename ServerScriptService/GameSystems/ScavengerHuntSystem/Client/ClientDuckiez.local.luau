-- 5.0 Duckiez: hides ducks this player already found, quacks nearby ducks (Settings >
-- Mute Duck Quacks), and shows the pickup toast. The server tags ducks "Duckiez" and
-- validates every pickup.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Information = require(ReplicatedStorage.Shared.Information) :: any
local Maid = require("@packages/Maid") :: any
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes")) :: any
local Utils = require(ReplicatedStorage.Shared.Utils) :: any
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion") :: any
local State = require(FusionPackage.State) :: any
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    DuckiezToast = require(FusionPackage.Components.HUD.DuckiezToast)
}

const EVENT_NAME = "CreatorSpotlight"
const TAG = "Duckiez"
const TOAST_DURATION = 4

local QuackSound = SoundService.SFX.Items.Quack
local player = Players.LocalPlayer
local duckMaids: { [Instance]: any } = {}
local hiddenDucks: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local isMuted = false
local toastScope: any = nil

local function getConfig(): any
    return Information.Events[EVENT_NAME].Duckiez or {}
end

local function isFound(duck: Instance): boolean
    local mapName = duck:GetAttribute("DuckiezMap")
    local replica = Nodes.GET_PLAYER_REPLICA:InvokeSelf()
    local eventData = replica and replica.Data.EventData or {}
    local spotlightData = eventData[EVENT_NAME] or {}
    local found = spotlightData.Duckiez and spotlightData.Duckiez[mapName] or {}
    return table.find(found, duck.Name) ~= nil
end

local function getPosition(duck: Instance): Vector3?
    if duck:IsA("BasePart") then
        return duck.Position
    elseif duck:IsA("Model") then
        return duck:GetPivot().Position
    end
    return nil
end

-- Hidden only for this player; other players still see the duck until they find it too.
local function hideDuck(duck: Instance)
    local maid = duckMaids[duck]
    if maid then
        maid:DoCleaning()
    end
    for _, part in duck:GetDescendants() do
        if part:IsA("BasePart") then
            part.LocalTransparencyModifier = 1
        end
    end
    if duck:IsA("BasePart") then
        duck.LocalTransparencyModifier = 1
    end
    duck:RemoveTag("Interactable")

    -- ClientInteractableHandler keeps its prompt when the tag goes, so drop it here (and
    -- any it adds later).
    if hiddenDucks[duck] then
        return
    end
    hiddenDucks[duck] = true
    local function removePrompt(child: Instance)
        if child:IsA("ProximityPrompt") then
            child.Enabled = false
            task.defer(child.Destroy, child)
        end
    end
    for _, child in duck:GetChildren() do
        removePrompt(child)
    end
    duck.ChildAdded:Connect(removePrompt)
end

local function quack(duck: Instance)
    if duck:IsA("BasePart") then
        Utils:PlaySound(duck, QuackSound)
    end
end

local function trackDuck(duck: Instance)
    if duckMaids[duck] then
        return
    end
    if isFound(duck) then
        hideDuck(duck)
        return
    end

    local maid = Maid.new()
    duckMaids[duck] = maid
    maid:GiveTask(task.spawn(function()
        local initRandomness = math.random(0, getConfig().QuackInterval or 10)
        task.wait(initRandomness)
        while duck.Parent do
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
            local position = getPosition(duck)
            if
                not isMuted
                and root
                and position
                and (root.Position - position).Magnitude <= (getConfig().QuackRange or 40)
            then
                quack(duck)
            end
            task.wait((getConfig().QuackInterval or 10) + math.random() * (getConfig().QuackRandomnessSec or 2))
        end
    end))
end

local function untrackDuck(duck: Instance)
    local maid = duckMaids[duck]
    if maid then
        maid:Destroy()
        duckMaids[duck] = nil
    end
end

local function showToast(total: number, mapName: string?, mapFound: number?, mapTotal: number?)
    if toastScope then
        toastScope:doCleanup()
    end
    local currentScope = scoped(Fusion, State, Components)
    toastScope = currentScope
    currentScope:ScreenGui({
        Name = "DuckiezToast",
        DisplayOrder = 20,

        [Fusion.Children] = currentScope:DuckiezToast({
            Total = total,
            MapName = mapName,
            MapFound = mapFound,
            MapTotal = mapTotal
        })
    })
    task.delay(TOAST_DURATION, function()
        if toastScope == currentScope then
            currentScope:doCleanup()
            toastScope = nil
        end
    end)
end

Nodes.BIND_SETTING:InvokeSelf("MuteDuckQuacks", function(value: boolean)
    isMuted = value == true
end)

Nodes.DUCKIEZ_FOUND:Connect(function(duck: unknown, total: unknown, mapFound: unknown, mapTotal: unknown)
    local mapName: string? = nil
    if typeof(duck) == "Instance" then
        hideDuck(duck)
        mapName = duck:GetAttribute("DuckiezMap") :: string?
    end
    if typeof(total) == "number" then
        showToast(
            total,
            mapName,
            if typeof(mapFound) == "number" then mapFound else nil,
            if typeof(mapTotal) == "number" then mapTotal else nil
        )
    end
end)

CollectionService:GetInstanceAddedSignal(TAG):Connect(trackDuck)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(untrackDuck)
for _, duck in CollectionService:GetTagged(TAG) do
    task.spawn(trackDuck, duck)
end
