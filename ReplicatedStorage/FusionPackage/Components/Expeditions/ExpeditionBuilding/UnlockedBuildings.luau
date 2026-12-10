local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    CanScroll = require(Package.Components.Processors.CanScroll),
    ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    PreviewNext: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Title = "Your Buildings",
    Padding = UDim.new(0, 8),
    DisplayedStats = {
        "SecondsPerFuel",
        "ExpRate"
    }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates = props.BuildingStates
    local buildingUpgrades = Dependencies.Information.Expeditions.BuildingUpgrades
    local upgrade = scope:Switch(props.PreviewNext)({
        Default = buildingStates.Upgrade,
        [true] = buildingStates.NextUpgrade
    })

    local unlockedBuildings = scope:Computed(function(use, scope: typeof(scope))
        local buildingUpgrades = use(buildingUpgrades) or {}
        local buildingName = use(buildingStates.Building)
        local isPreviewing = use(props.PreviewNext)
        local currentUpgrade = use(upgrade)
        local output = {}

        for building, upgrades in buildingUpgrades do
            local previousRequirement = 0
            local highestUpgrade

            for upgrade, upgradeInfo in upgrades do
                local requiredBuildings = upgradeInfo.RequiredBuildings or {}
                local requiredUpgrade = requiredBuildings[buildingName] or previousRequirement
                local isShown

                if isPreviewing then
                    isShown = requiredUpgrade == currentUpgrade
                else
                    isShown = requiredUpgrade <= currentUpgrade
                end
                if isShown then
                    highestUpgrade = upgrade
                elseif not isPreviewing then
                    break
                end

                previousRequirement = requiredUpgrade
            end
            if highestUpgrade then
                output[building] = highestUpgrade
            end
        end
        return output
    end)

    -- Styling
    local gradient = props.Gradient
    local scrollingFrame = scope:Value()
    local canScroll = scope:CanScroll(scrollingFrame)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Title = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Title,
                TextSize = 20,
                TextGradient = gradient,
                GradientRotation = 90,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }),
            scope:DarkGrayScrollingFrame({
                BackgroundTransparency = 1,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = scope:Switch(canScroll)({
                            [false] = UDim.new(0, 12),
                            [true] = UDim.new(0, 24)
                        }),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:ForPairs(
                        unlockedBuildings,
                        function(use, scope: typeof(scope), buildingName: string, unlockedLevel: number)
                            local buildingStates = scope:ExpeditionBuildingProcessor({
                                Building = buildingName
                            })

                            return buildingName,
                                scope:DarkGrayBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    StrokeTransparency = 1,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 8),
                                    CornerRadius = UDim.new(0, 6),
                                    LayoutOrder = -unlockedLevel,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 8),
                                            PaddingRight = UDim.new(0, 12),
                                            PaddingTop = UDim.new(0, 8),
                                            PaddingBottom = UDim.new(0, 8)
                                        },
                                        scope:Icon_26px({
                                            Icon = buildingStates.Icon
                                        }),
                                        Name = scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = buildingStates.Name,
                                            TextSize = 20,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            TextWrapped = true,
                                            LayoutOrder = 10,

                                            [Children] = scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        }),
                                        Value = scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Switch(props.PreviewNext)({
                                                Default = scope:Output(
                                                    string.format,
                                                    `Lvl {Utils.weight(Utils.transparency("%i", 0), "ExtraBold")} / %i`,
                                                    buildingStates.Upgrade,
                                                    unlockedLevel
                                                ),
                                                [true] = scope:Output(
                                                    string.format,
                                                    `Max Level increased to {Utils.weight(
                                                        Utils.transparency("%i", 0),
                                                        "ExtraBold"
                                                    )}`,
                                                    unlockedLevel
                                                )
                                            }),
                                            TextSize = 20,
                                            TextTransparency = 0.25,
                                            TextXAlignment = Enum.TextXAlignment.Right,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            LayoutOrder = 20
                                        })
                                    }
                                })
                        end
                    )
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
