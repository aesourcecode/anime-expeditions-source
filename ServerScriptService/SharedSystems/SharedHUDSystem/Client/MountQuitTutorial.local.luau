local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    QuitTutorial = require(FusionPackage.Components.HUD.QuitTutorial)
}

-- Lobby: top centre, above the message feed. Match: top right, clear of the lesson
-- captions.
const LOBBY_POSITION = UDim2.new(0.5, 0, 0, 12)
const MATCH_POSITION = UDim2.new(1, -16, 0, 16)

local scope = Fusion.scoped(Fusion, State, Components)
local tutorialStatus = scope:KeyOf(Dependencies.PlayerData, "Tutorial", "Status")

local screenGui = scope:ScreenGui({
    Name = "QuitTutorial",
    DisplayOrder = 150,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(tutorialStatus) ~= "Active" then
            return nil
        end
        return scope:QuitTutorial({
            Position = scope:Switch(Shared.IsInGame)({
                [false] = LOBBY_POSITION,
                [true] = MATCH_POSITION
            }),
            AnchorPoint = scope:Switch(Shared.IsInGame)({
                [false] = Vector2.new(0.5, 0),
                [true] = Vector2.new(1, 0)
            }),
            OnConfirm = function()
                Nodes.QUIT_TUTORIAL:FireServer()
            end
        })
    end)
})
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
