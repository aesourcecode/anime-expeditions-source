local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Tracking = require(ReplicatedStorage.Shared.StarMissionTracking)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Processor = require(Package.Components.Processors.StarMissionProgress)
local Components = {
    Block = require(Package.Components.Base.Block),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StarMissionProgressProcessor = Processor
}

export type Properties = Processor.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Only mounted objectives subscribe to their specific replicated counters.
    local progressStates = scope:StarMissionProgressProcessor(props)

    return scope:Computed(function(use, scope: typeof(scope))
        local conditions = use(progressStates.Conditions)
        if not conditions then
            return nil
        end

        return scope:Block({
            Name = "StarMissionProgress",
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Padding = UDim.new(0, 8),
            LayoutOrder = 20,

            [Children] = scope:ForPairs(conditions, function(use, scope: typeof(scope), index, condition)
                local metric = Tracking.Metrics[condition.ValueName]
                local current
                if metric.Source == "Game" then
                    current = scope:KeyOf(progressStates.GameState, metric.Key)
                elseif metric.Source == "Player" then
                    current = scope:KeyOf(progressStates.GamePlayerState, condition.ValueName)
                else
                    current = scope:KeyOf(progressStates.GamePlayerState, "StarMissionStats", condition.ValueName)
                end

                -- Update properties in place; changing a count never rebuilds the row.
                local status = scope:Computed(function(use)
                    return Tracking.GetStatus(condition, use(current))
                end)
                local progress = scope:Computed(function(use)
                    local _, fraction = Tracking.GetStatus(condition, use(current))
                    return fraction
                end)
                local function formatAmount(amount: number): string
                    local number = Utils.formatNumber(amount, 2)
                    return if metric.Currency then `¥{number}` else number
                end

                local label = scope:Computed(function(use)
                    local value = use(current)
                    if use(status) == "Waiting" then
                        return `{metric.Label}: — / {formatAmount(condition.Value)}`
                    end
                    return `{metric.Label}: {formatAmount(value)} / {formatAmount(condition.Value)}`
                end)
                local hint = scope:Computed(function(use)
                    local state, _, difference = Tracking.GetStatus(condition, use(current))
                    if state == "Waiting" then
                        return "Waiting for mission data"
                    elseif state == "Exceeded" then
                        return `{formatAmount(difference)} over limit`
                    elseif state == "WithinLimit" then
                        return `{formatAmount(difference)} remaining · Win to finish`
                    elseif state == "Needed" then
                        return `{formatAmount(difference)} more needed`
                    elseif state == "AtLimit" and condition.Value > 0 and condition.CheckType == "AtMost" then
                        return "At limit · Win to finish"
                    end
                    return "Requirement met · Win to finish"
                end)

                -- Reuse the native bar without idle effects or per-update animation.
                local gradient = scope:Computed(function(use)
                    local state = use(status)
                    if state == "Exceeded" or (state == "Needed" and metric.Source == "Game") then
                        return Colors.Gradients.Red
                    elseif state == "AtLimit" and condition.Value > 0 and condition.CheckType == "AtMost" then
                        return Colors.Gradients.Yellow
                    elseif state == "Met" or state == "AtLimit" then
                        return Colors.Gradients.Green
                    end
                    return use(props.Gradient) or Colors.Gradients.Yellow
                end)
                local hintColor = scope:Computed(function(use)
                    local state = use(status)
                    if state == "Exceeded" or (state == "Needed" and metric.Source == "Game") then
                        return Colors.Red
                    end
                    return Colors.White
                end)

                return index,
                    scope:Block({
                        Name = condition.ValueName,
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = index,

                        [Children] = {
                            scope:LabeledBar({
                                Name = "Counter",
                                Size = UDim2.new(1, 0, 0, 8),
                                Progress = progress,
                                Gradient = gradient,
                                Text = label,
                                TextSize = 14,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                HorizontalPadding = UDim.new(),
                                UseSpring = false,
                                IdleShine = false,
                                ShineOnProgress = false,
                                BounceOnProgress = false,
                                Divisions = 0
                            }),
                            scope:StyledTextLabel({
                                Name = "Status",
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = hint,
                                TextSize = 14,
                                TextColor3 = hintColor,
                                TextTransparency = 0.1,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                LayoutOrder = 10
                            })
                        }
                    })
            end)
        })
    end)
end
