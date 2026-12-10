local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ShoPhotoFramePrompt = require(Package.Components.Prompts.ShoPhotoFrame),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local story = {}
story.fusion = Fusion

story.controls = {}

story.story = function(props)
    local scope = scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local playerData = peek(Dependencies.PlayerData)
            playerData.ItemData.TornPhoto = {
                Amount = 5
            }

            local function prompt()
                scope:ShoPhotoFramePrompt({})
            end

            scope:TooltipController({})
            prompt()

            scope:PrimaryButton({
                Size = UDim2.fromOffset(240, 56),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = "Test Prompt",
                Parent = props.target,

                [OnEvent("Activated")] = prompt
            })
        end)
    )

    return function()
        scope:doCleanup()
    end
end

return story
