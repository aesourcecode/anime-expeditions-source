local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local Rules = require(game.ReplicatedStorage.Shared.FourthGateRules)
local State = require(Package.State)
local UILabs = require("./ui-labs")
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    FourthGatePrompt = require(Package.Components.Prompts.FourthGate)
}
local Cases = { "Act 1", "Act 2", "Act 3", "Reward Pending", "Inactive", "Completed" }

return {
    fusion = Fusion,
    controls = { Case = UILabs.Choose(Cases, 1) },
    story = function(props)
        local scope = Fusion.scoped(Fusion, State, Components)
        local case = props.controls.Case
        local index = table.find(Cases, case)
        local clears = {}
        for stage = 1, math.min(index - 1, Rules.StageCount) do
            clears[tostring(stage)] = true
        end
        local run = if case == "Inactive"
            then nil
            else { Id = "preview", Clears = clears, Completed = case == "Completed" }
        local status = scope:Value("No navigation requested")
        local oldDifficulty = Fusion.peek(scope:GetState("SelectedDifficulty"))
        local prompt

        local function open()
            if prompt then
                prompt:doCleanup()
            end
            prompt = scope:FourthGatePrompt({
                Run = run,
                OnSelect = function(queueData)
                    status:set(
                        `Selected: {queueData.Gamemode} / {queueData.MapName} / {queueData.ActName} / {queueData.Difficulty}`
                    )
                end
            })
        end

        scope:Block({
            Size = UDim2.fromOffset(600, 100),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Parent = props.target,
            [Fusion.Children] = {
                scope:PrimaryButton({
                    Size = UDim2.fromOffset(220, 44),
                    Text = "Preview 4th Gate",
                    [Fusion.OnEvent("Activated")] = open
                }),
                scope:StyledTextLabel({
                    Size = UDim2.fromOffset(600, 40),
                    Text = status,
                    TextSize = 16,
                    LayoutOrder = 10
                })
            }
        })
        return function()
            scope:GetState("SelectedDifficulty"):set(oldDifficulty)
            scope:doCleanup()
        end
    end
}
