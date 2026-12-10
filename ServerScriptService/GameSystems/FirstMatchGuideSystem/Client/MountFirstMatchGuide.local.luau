local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local VisualHold = require(Package.Components.Game.FirstMatchGuide.VisualHold)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    FirstMatchGuide = require(Package.Components.Game.FirstMatchGuide)
}

local scope = scoped(Fusion, State, Components)
local guide = scope:GetState("FirstMatchGuide")
guide:set(nil)

local screenGui = scope:ScreenGui({
    Name = "FirstMatchGuide",
    DisplayOrder = 100,
    ScreenInsets = Enum.ScreenInsets.None,
    ClipToDeviceSafeArea = false,
    [Children] = scope:Computed(function(use, scope: typeof(scope))
        local current = use(guide)
        if not current or not use(Shared.IsInGame) then
            return
        end
        return scope:FirstMatchGuide({
            Guide = current
        })
    end)
})
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local heldGame = scope:AttributeOf(Players.LocalPlayer, "FirstMatchGuideHeldGame")
scope
    :Observer(scope:Computed(function(use, scope: typeof(scope))
        local gameId = use(heldGame)
        if gameId then
            table.insert(scope, VisualHold.new(gameId))
        end
    end))
    :onChange(function() end)

scope:Observer(Shared.IsInGame):onChange(function()
    if not peek(Shared.IsInGame) then
        guide:set(nil)
    end
end)

table.insert(
    scope,
    Nodes.FIRST_MATCH_GUIDE_STATE:Connect(function(payload, clearedToken)
        local current = peek(guide)
        if not payload then
            if current and current.Token == clearedToken then
                guide:set(nil)
            end
            return
        end
        local samePrompt = current and current.Token == payload.Token
        if samePrompt and current.Step >= payload.Step then
            return
        end
        if not samePrompt then
            Nodes.CLOSE_ALL_MENUS:FireSelf()
        end
        guide:set(payload)
    end)
)

local readyElapsed = 3
table.insert(
    scope,
    Nodes.FIRST_MATCH_GUIDE_READY:Connect(function()
        Nodes.FIRST_MATCH_GUIDE_READY:FireServer()
    end)
)
table.insert(
    scope,
    RunService.Heartbeat:Connect(function(delta: number)
        readyElapsed += delta
        if readyElapsed < 3 then
            return
        end
        readyElapsed = 0
        Nodes.FIRST_MATCH_GUIDE_READY:FireServer()
    end)
)

script.Destroying:Connect(function()
    guide:set(nil)
    scope:doCleanup()
end)
