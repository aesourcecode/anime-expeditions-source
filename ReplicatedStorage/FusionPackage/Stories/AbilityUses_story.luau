local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local AbilityButton = require(Package.Components.Game.GameUnitView.AbilityButton)
local AbilityLabel = require(Package.Components.Tooltips.AssetTooltip.Equipment.AbilityLabel)
local AbilityProcessor = require(Package.Components.Processors.Ability)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}
return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local root = scope:New "Frame" {
        Name = "AbilityUsesPreview",
        Size = UDim2.fromOffset(1120, 420),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Colors.DarkerGray,
        Parent = target
    }
    for index, config in
        {
            { Title = "Uses Only", Remaining = 3, Duration = 0 },
            { Title = "Uses + Cooldown", Remaining = 2, Duration = 20 },
            { Title = "Global Uses, None Left", Remaining = 0, Duration = 0, UsesType = "Global" }
        }
    do
        local remaining = scope:Value(config.Remaining)
        local timer = scope:Value(if index == 2 then 12 else 0)
        local hasCooldown = scope:Computed(function(use)
            return use(timer) > 0
        end)
        local outOfUses = scope:Computed(function(use)
            return use(remaining) <= 0
        end)
        local native = AbilityProcessor(scope, { Ability = "HinataAbility2" })
        local abilityStates = Utils.merge(native, {
            Cooldown = config.Duration,
            CooldownType = "Local",
            MaximumUses = 3,
            UsesType = config.UsesType or "Local",
            RemainingUses = remaining,
            HasUses = true,
            IsOutOfUses = outOfUses,
            CooldownStates = {
                HasCooldown = hasCooldown,
                TimeLeft = timer,
                Duration = config.Duration,
                Progress = scope:Computed(function(use)
                    return if config.Duration > 0 then 1 - use(timer) / config.Duration else 1
                end)
            }
        })
        local card = scope:Block({
            Size = UDim2.fromOffset(344, 380),
            AutomaticSize = Enum.AutomaticSize.None,
            Position = UDim2.fromOffset(20 + (index - 1) * 368, 20),
            Padding = UDim.new(0, 16),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Parent = root,
            [Children] = {
                scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = config.Title,
                    TextSize = 20,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                    LayoutOrder = 0
                }),
                AbilityButton(scope, {
                    AbilityStates = abilityStates,
                    HideAuto = true,
                    Size = UDim2.fromOffset(88, 88),
                    LayoutOrder = 1,
                    [OnEvent("Activated")] = function()
                        remaining:set(math.max(0, Fusion.peek(remaining) - 1))
                        timer:set(config.Duration)
                    end
                }),
                AbilityLabel(scope, { AbilityStates = abilityStates, HideUpgrade = true, LayoutOrder = 2 }),
                scope:Block({
                    Size = UDim2.new(1, 0, 0, 36),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 3,
                    [Children] = {
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(150, 36),
                            Text = "Restore Use",
                            TextSize = 16,
                            Gradient = Colors.Gradients.Green,
                            [OnEvent("Activated")] = function()
                                remaining:set(math.min(3, Fusion.peek(remaining) + 1))
                            end
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(150, 36),
                            Text = "Clear Cooldown",
                            TextSize = 16,
                            Gradient = Colors.Gradients.Grey,
                            [OnEvent("Activated")] = function()
                                timer:set(0)
                            end
                        })
                    }
                })
            }
        })
    end
    return function()
        scope:doCleanup()
    end
end
