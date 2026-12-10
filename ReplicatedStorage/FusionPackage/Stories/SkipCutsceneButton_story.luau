local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local scoped = Fusion.scoped

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SkipCutsceneButton = require(Package.Components.HUD.SkipCutsceneButton)
}

return function(target, parentScope: Fusion.Scope?)
    local scope = if parentScope then innerScope(parentScope, Fusion, Components) else scoped(Fusion, Components)

    -- States
    local isPlaying = scope:Value(true)
    local status = scope:Computed(function(use)
        return if use(isPlaying) then "Cutscene playing" else "Cutscene skipped"
    end)

    -- Callbacks
    local function restartCutscene()
        isPlaying:set(true)
    end

    local function skipCutscene()
        isPlaying:set(false)
    end

    scope:New "Frame" {
        Name = "SkipCutscenePreview",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(34, 38, 48),
        BorderSizePixel = 0,
        Parent = target,

        [Children] = {
            scope:StyledTextLabel({
                Size = UDim2.new(1, -48, 0, 32),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = status,
                TextSize = 22
            }),

            scope:PrimaryButton({
                Size = UDim2.fromOffset(160, 48),
                Position = UDim2.fromOffset(24, 24),
                AnchorPoint = Vector2.zero,
                Text = "Restart Preview",
                TextSize = 18,

                [OnEvent("Activated")] = restartCutscene
            }),

            scope:SkipCutsceneButton({
                Visible = isPlaying,
                OnSkip = skipCutscene
            })
        }
    }

    return function()
        scope:doCleanup()
    end
end
