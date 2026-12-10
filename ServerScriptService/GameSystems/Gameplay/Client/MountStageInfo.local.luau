local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    StageInfo = require(FusionPackage.Components.Menu.StageInfo)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:GetState("StageInfoEnabled")
local gamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")
local activeDialogue = scope:GetState("ActiveDialogue", {})

local isStageInfoEnabled = scope:Switch(gamemode)({
    Default = true,
    Lobby = false,
    Sandbox = false
})

Nodes.REGISTER_MENU:InvokeSelf("StageInfo", isEnabled)

scope:ScreenGui({
    Name = "StageInfo",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) and use(Shared.IsInGame) and use(isStageInfoEnabled) then
            return scope:StageInfo({})
        end
    end)
})

scope:BindInputBegan("ToggleStageInfo", function()
    if peek(Shared.IsInGame) and peek(isStageInfoEnabled) and not next(peek(activeDialogue)) then
        Actions.ToggleMenu("StageInfo")
    end
end)

scope:Observer(Shared.IsInGame):onChange(function()
    if not peek(Shared.IsInGame) then
        isEnabled:set(false)
    end
end)
