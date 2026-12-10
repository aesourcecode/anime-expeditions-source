if not game:IsLoaded() and game:GetService("RunService"):IsRunning() then
    game.Loaded:Wait()
end

local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    UnitProcessors = require(Package.Components.Base.SplitTextLabel.Processors.SharedUnitProcessors),
    QuestProcessors = require(Package.Components.Base.SplitTextLabel.Processors.SharedQuestProcessors)
}

local TextProcessors = {}
local scope = innerScope(Dependencies.scope, Fusion, State, Components)

TextProcessors.Unit = scope:UnitProcessors({})
TextProcessors.Quest = scope:QuestProcessors({
    TooltipProcessors = TextProcessors.Unit
})

return TextProcessors
