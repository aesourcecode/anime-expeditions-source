local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

-- The step HUD elements are revealed against (see Information.TutorialHUD), or nil when
-- the tutorial isn't Active.
return function(scope: Fusion.Scope): Fusion.UsedAs<number?>
    local scope = innerScope(scope, Fusion, State)
    local status = scope:KeyOf(Dependencies.PlayerData, "Tutorial", "Status")
    local step = scope:KeyOf(Dependencies.PlayerData, "Tutorial", "Step")
    local lessonStep = scope:AttributeOf(Players.LocalPlayer, "TutorialLesson")

    return scope:Computed(function(use)
        return TutorialHUD.GetStep(use(status), use(step), use(lessonStep))
    end)
end
