local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Utils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    PreReleaseAFKChamber = require(FusionPackage.Components.Menu.PreRelease),
    AFKChamber = require(FusionPackage.Components.Menu.AFKChamber)
}

local scope = scoped(Fusion, State, Components)
local preReleaseData = scope:KeyOf(Dependencies.SessionData, "PreReleaseChamber")
local isPreRelease = scope:IsValid(preReleaseData)

local screenGui = scope:ScreenGui({
    Name = "AFKChamber",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(Shared.IsInAFKChamber) then
            return
        end

        local disabledEffects = Utils:DisableEffects()
        Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(false)

        table.insert(scope, Utils:DisableMovement())

        local charSpawnCleanup

        table.insert(
            scope,
            player.CharacterAdded:Connect(function()
                task.defer(function()
                    if peek(Shared.IsInAFKChamber) then
                        if charSpawnCleanup then
                            charSpawnCleanup()
                        end
                        charSpawnCleanup = Utils:DisableMovement()
                    end
                end)
            end)
        )

        table.insert(scope, Nodes.HIDE_HUD:InvokeSelf())
        table.insert(scope, function()
            if charSpawnCleanup then
                charSpawnCleanup()
                charSpawnCleanup = nil
            end
            Utils:EnableEffects(disabledEffects)
            Nodes.TOGGLE_INPUT_BINDINGS:FireSelf(true)
        end)

        Nodes.HIDE_PLAYERS:FireSelf()
        table.insert(scope, function()
            Nodes.SHOW_PLAYERS:FireSelf()
        end)

        if use(isPreRelease) then
            return scope:PreReleaseAFKChamber({})
        end
        return scope:AFKChamber({})
    end)
})
screenGui:AddTag("FreecamWhitelist")
screenGui:AddTag("AlwaysEnabled")

scope:BindAction("PreRelease_ClaimMilestone", function(index: number)
    Nodes.PRE_RELEASE_CLAIM_MILESTONE:FireServer(index)
end)

scope:BindAction("AFKChamber_ReturnToLobby", function()
    Nodes.REQUEST_AFK_LEAVE:FireServer()
end)

scope:BindAction("AFKChamber_SelectStage", function(...)
    Nodes.AFK_CHAMBER_SET_STAGE:FireServer(...)
end)

Nodes.CLIENT_IS_IN_AFK_CHAMBER:Connect(function()
    return peek(Shared.IsInAFKChamber)
end)
