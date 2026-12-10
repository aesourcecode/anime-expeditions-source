local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local UpgradeProcessor = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeProcessor)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    UpgradeProcessor = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeProcessor)
}

type Properties = UpgradeProcessor.Properties & {
    UpgradeStates: UpgradeProcessor.State?,
    DisableInputs: Fusion.UsedAs<boolean>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local upgradeStates: UpgradeProcessor.State = props.UpgradeStates or scope:UpgradeProcessor(props)

    -- Styling

    return scope:BaseTooltip(Utils.merge(props, {
        Size = UDim2.fromOffset(360, 0),
        Title = scope:Fallback(upgradeStates.Name, upgradeStates.NextUpgradeKey),
        Subtitle = scope:Output(string.format, "Upgrade %i/%i", upgradeStates.CurrentLevel, upgradeStates.MaxLevel),
        SubtitleGradient = upgradeStates.Gradient,
        SubtitleGradientRotation = 90,
        Description = scope:Switch(upgradeStates.IsUnlocked)({
            Default = scope:KeyOf(upgradeStates.NextInfo, "Description"),
            [true] = scope:KeyOf(upgradeStates.CurrentInfo, "Description")
        }),
        Gradient = upgradeStates.Gradient,
        BottomPadding = UDim.new(0, 0),

        Inputs = scope:Computed(function(use, scope: typeof(scope))
            if not use(props.DisableInputs) and not use(upgradeStates.IsMaxed) then
                return {
                    MouseLeftButton = {
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local lockedReason = use(upgradeStates.LockedReason)

                            if lockedReason == "Locked" then
                                return "Unlock previous upgrades first!"
                            end
                            if lockedReason == "BuildingUpgrade" then
                                local requiredBuildingUpgrade = use(upgradeStates.RequiredBuildingUpgrade) or 1
                                return `Requires Research Lab Level {requiredBuildingUpgrade}!`
                            end
                            if not use(upgradeStates.RequirementStates.HasSufficient) then
                                return `Insufficient Requirements!`
                            end
                            if use(upgradeStates.IsUnlocked) then
                                return "Click to Upgrade!"
                            end
                            return `Click to Unlock!`
                        end),
                        Disabled = scope:Or(
                            scope:Not(upgradeStates.IsUnlockable),
                            scope:Not(upgradeStates.RequirementStates.HasSufficient)
                        )
                    }
                }
            end
        end),

        Content = {
            NextDescription = scope:Computed(function(use, scope: typeof(scope))
                if use(upgradeStates.IsUnlocked) and not use(upgradeStates.IsMaxed) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 2),
                        LayoutOrder = 5,

                        [Children] = {
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "Next Upgrade:",
                                TextGradient = upgradeStates.Gradient,
                                TextSize = 18,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextXAlignment = Enum.TextXAlignment.Left
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:KeyOf(upgradeStates.NextInfo, "Description"),
                                TextSize = 18,
                                TextTransparency = 0.15,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextWrapped = true,
                                LayoutOrder = 10
                            })
                        }
                    })
                end
            end),
            Requirements = scope:Computed(function(use, scope: typeof(scope))
                if use(upgradeStates.IsMaxed) then
                    return
                end

                local hasRequiredUpgrade = scope:Computed(function()
                    local currentUpgrade = use(upgradeStates.ResearchLabStates.Upgrade) or 0
                    local required = use(upgradeStates.RequiredBuildingUpgrade) or 0
                    return (currentUpgrade >= required)
                end)

                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 4),
                    LayoutOrder = 20,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Requirements:",
                            TextGradient = upgradeStates.Gradient,
                            TextSize = 18,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            TextXAlignment = Enum.TextXAlignment.Left
                        }),
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:StyledVirtualScroller({
                                    RequirementStates = upgradeStates.RequirementStates,
                                    SlotSize = 108,
                                    ItemHeight = 100,
                                    ScrollingDirection = Enum.ScrollingDirection.X,
                                    ScrollingFrameConstructor = Components.RequirementScroller,
                                    Interactable = scope:Fallback(props.DisableInputs, false)
                                }),
                                scope:DarkGrayLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Label = "Research Lab",
                                    Text = scope:Output(
                                        string.format,
                                        "Level %i",
                                        upgradeStates.RequiredBuildingUpgrade
                                    ),
                                    PaddingTop = UDim.new(0, 4),
                                    PaddingBottom = UDim.new(0, 4),
                                    LayoutOrder = 10,

                                    Content = scope:Icon_26px({
                                        Icon = scope:Switch(hasRequiredUpgrade)({
                                            Default = Images.Icons_26px.Check,
                                            [false] = Images.Icons_26px.Close
                                        }),

                                        ImageGradient = scope:Switch(hasRequiredUpgrade)({
                                            Default = Colors.Gradients.Green,
                                            [false] = Colors.Gradients.Red
                                        }),

                                        LayoutOrder = 100
                                    })
                                })
                            }
                        }),
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 4),
                            LayoutOrder = 20,

                            [Children] = {
                                scope:ForPairs(
                                    scope:StableKeys(upgradeStates.Requires),
                                    function(use, scope: typeof(scope), index: number)
                                        local requiredUpgrade = scope:KeyOf(upgradeStates.Requires, index)
                                        local upgradeStates = scope:UpgradeProcessor({
                                            UpgradeKey = requiredUpgrade
                                        })

                                        return index,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                if use(upgradeStates.IsUnlocked) then
                                                    return
                                                end

                                                return scope:DarkGrayLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Label = upgradeStates.Name,
                                                    Text = "",
                                                    PaddingTop = UDim.new(0, 4),
                                                    PaddingBottom = UDim.new(0, 4),
                                                    LayoutOrder = 20 + index,

                                                    Content = scope:Icon_26px({
                                                        Icon = scope:Switch(upgradeStates.IsUnlocked)({
                                                            Default = Images.Icons_26px.Close,
                                                            [true] = Images.Icons_26px.Check
                                                        }),
                                                        ImageGradient = scope:Switch(upgradeStates.IsUnlocked)({
                                                            Default = Colors.Gradients.Red,
                                                            [true] = Colors.Gradients.Green
                                                        }),
                                                        LayoutOrder = 100
                                                    })
                                                })
                                            end)
                                    end
                                )
                            }
                        })
                    }
                })
            end)
        }
    }))
end
