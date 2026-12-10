local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage:WaitForChild("Shared"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui)
}
local scope = scoped(Fusion, State, Components)
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer.PlayerGui
local activeDialogue = scope:GetState("ActiveDialogue", {})
local isDisabled = scope:GetState("ScreenDimDisabled", false)

local dimBlacklist = {
    Play = true,
    UnitManager = true,
    StageInfo = true,
    AutoPlaySettings = true,
    Events = true,
    EventMenu = true,
    ExpeditionUpgrades = true,
    ExpeditionShop = true,
    Fishing = true,
    AvatarEditor = true
}
local isInDialogue = scope:IsFilled(activeDialogue)
local isMenuDimmed = scope:And(Shared.IsMenuOpen, scope:IsInvalid(scope:Switch(Shared.ActiveMenu)(dimBlacklist)))
local isDimmed = scope:And(scope:Or(isMenuDimmed, isInDialogue), scope:Not(isDisabled, Shared.IsCutsceneActive))

-- Dimming
local screenGui = scope:ScreenGui({
    Name = "ScreenDim",
    DisplayOrder = -1000,
    Parent = playerGui,

    [Children] = scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Colors.DarkerGray,
        BackgroundTransparency = scope:Spring(
            scope:Switch(isDimmed)({
                [true] = 0.5,
                [false] = 1
            }),
            12
        )
    }
})
screenGui:AddTag("AlwaysEnabled")

-- FoV & Blurring
local blurScope: typeof(scope)
local disabledBlurs = {}

local function createBlur()
    for _, child in Lighting:GetChildren() do
        if not child:IsA("BlurEffect") then
            continue
        end
        if not child.Enabled then
            continue
        end

        child.Enabled = false
        disabledBlurs[child] = true
    end

    blurScope = scope.innerScope(scope, Fusion, State, Components)
    blurScope:New "BlurEffect" {
        Size = blurScope:Lerp(0, 10, blurScope:Intro(12)),
        Enabled = true,
        Parent = Lighting
    }
end

local function clearBlur()
    blurScope:doCleanup()
    blurScope = nil

    for blur: BlurEffect in disabledBlurs do
        blur.Enabled = true
    end
    table.clear(disabledBlurs)
end

local function tweenFoV(value: number)
    local fovTween = TweenService:Create(
        workspace.CurrentCamera,
        TweenInfo.new(0.5, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out),
        { FieldOfView = value }
    )
    fovTween:Play()
end

scope:Observer(isDimmed):onChange(function()
    local isDimmed = peek(isDimmed)
    Nodes.SCREEN_DIMMED:Set(isDimmed)

    if isDimmed then
        tweenFoV(65)
        createBlur()
    else
        tweenFoV(70)
        clearBlur()
    end
end)
