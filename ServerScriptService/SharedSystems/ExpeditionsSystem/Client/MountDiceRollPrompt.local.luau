local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped

local Components = {
    DiceRollPrompt = require(FusionPackage.Components.Prompts.DiceRoll)
}

local scope = scoped(Fusion, State, Components)
local _random = Random.new()
local promptScope

local function promptDiceRoll(result: number, difficultyClass: number, onClose: (() -> ())?, bonus: number?)
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    promptScope = scope:DiceRollPrompt({
        Result = result,
        DifficultyClass = difficultyClass,
        Bonus = bonus,

        OnClose = function()
            promptScope = nil

            if onClose then
                onClose()
            end
        end
    })
end

Nodes.PROMPT_DICE_ROLL:Connect(promptDiceRoll)
