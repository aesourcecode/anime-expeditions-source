local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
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
    GrayStroke = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Title = "Research Stats",
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates = props.BuildingStates

    -- Upgrades
    local upgrades = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree.UpgradeInfo
    local unlockedUpgrades = scope:Fallback(scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Upgrades"), {})
    local availableUpgrades = scope:Computed(function(use, scope: typeof(scope))
        local buildingUpgrade = use(buildingStates.Upgrade) or 0
        local upgrades = use(upgrades) or {}
        local output = {}

        for upgradeId, upgradeInfo in upgrades do
            -- if upgradeInfo.Root then continue end

            local requiredBuildingUpgrade = upgradeInfo.RequiredBuildingUpgrade or 0
            if requiredBuildingUpgrade <= buildingUpgrade then
                output[upgradeId] = upgradeInfo
            end
        end
        return output
    end)
    -- local unlockedUpgradeCount = scope:Length(unlockedUpgrades)

    local unlockedUpgradeCount = scope:Computed(function(use)
        local unlockedUpgrades = use(unlockedUpgrades) or {}
        local upgrades = use(upgrades) or {}
        local count = 0

        for upgradeId, upgradeInfo in upgrades do
            if upgradeInfo.Root or unlockedUpgrades[upgradeId] then
                count += 1
            end
        end

        return count
    end)

    local totalUpgradeCount = scope:Length(upgrades)
    local availableUpgradeCount = scope:Length(availableUpgrades)

    -- Projects local projects =
    -- Dependencies.Information.Expeditions.Buildings.ResearchLab.Projects local
    -- availableProjects = scope:Computed(function(use, scope: typeof(scope)) local
    -- buildingUpgrade = use(buildingStates.Upgrade) or 0 local projects = use(projects)
    -- or {} local output = {}

    --  for projectId, projectInfo in projects do local requiredBuildingUpgrade =
    --  projectInfo.RequiredBuildingUpgrade or 0

    --      if requiredBuildingUpgrade <= buildingUpgrade then
    --          output[projectId] = projectInfo
    --      end
    --  end return output end) local totalProjectCount = scope:Length(projects) local
    --  availableProjectCount = scope:Length(availableProjects)

    -- Styling
    local gradient = props.Gradient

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
            scope:DarkGrayBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    UnlockedUpgrades = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:BlackBlock({
                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 4),
                                        PaddingRight = UDim.new(0, 4),
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Search
                                    })
                                }
                            }),
                            scope:MultiLabeledBar({
                                Size = UDim2.new(1, 0, 0, 12),
                                Gradient = gradient,
                                Progress = scope:Computed(function(use, scope: typeof(scope))
                                    local unlockedUpgradeCount = use(unlockedUpgradeCount) or 0
                                    local availableUpgradeCount = use(availableUpgradeCount) or 1
                                    return unlockedUpgradeCount / availableUpgradeCount
                                end),
                                HorizontalPadding = UDim.new(0, 12),
                                LayoutOrder = 10,

                                Labels = {
                                    [1] = {
                                        Text = "Unlocked Upgrades",
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    },
                                    [2] = {
                                        Text = scope:Output(
                                            string.format,
                                            `{Utils.weight(Utils.transparency("%i", 0), "ExtraBold")} / %i`,
                                            unlockedUpgradeCount,
                                            availableUpgradeCount
                                        ),
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    }
                                },

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    AvailableUpgrades = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:BlackBlock({
                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 4),
                                        PaddingRight = UDim.new(0, 4),
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Unlocked
                                    })
                                }
                            }),
                            scope:MultiLabeledBar({
                                Size = UDim2.new(1, 0, 0, 12),
                                Gradient = gradient,
                                Progress = scope:Computed(function(use, scope: typeof(scope))
                                    local availableUpgradeCount = use(availableUpgradeCount) or 0
                                    local totalUpgradeCount = use(totalUpgradeCount) or 1
                                    return availableUpgradeCount / totalUpgradeCount
                                end),
                                HorizontalPadding = UDim.new(0, 12),
                                LayoutOrder = 10,

                                Labels = {
                                    [1] = {
                                        Text = "Discovered Upgrades",
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    },
                                    [2] = {
                                        Text = scope:Output(
                                            string.format,
                                            `{Utils.weight(Utils.transparency("%i", 0), "ExtraBold")} / %i`,
                                            availableUpgradeCount,
                                            totalUpgradeCount
                                        ),
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    }
                                },

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    })
                    -- AvailableProjects = scope:Block { Size = UDim2.fromScale(1, 0),
                    -- AutomaticSize = Enum.AutomaticSize.Y, FillDirection =
                    -- Enum.FillDirection.Horizontal, VerticalAlignment =
                    -- Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8),
                    -- LayoutOrder = 20,

                    --  [Children] = { scope:BlackBlock { Content = { scope:New
                    --  "UIPadding" { PaddingLeft = UDim.new(0, 4), PaddingRight =
                    --  UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom =
                    --  UDim.new(0, 4), }, scope:Icon_26px { Icon =
                    --  Images.Icons_26px.Unlocked, }, }, }, scope:MultiLabeledBar { Size =
                    --  UDim2.new(1, 0, 0, 12), Gradient = gradient, Progress =
                    --  scope:Computed(function(use, scope: typeof(scope)) local
                    --  availableProjectCount = use(availableProjectCount) or 0 local
                    --  totalProjectCount = use(totalProjectCount) or 1 return
                    --  availableProjectCount / totalProjectCount end), HorizontalPadding =
                    --  UDim.new(0, 12), LayoutOrder = 10,

                    --          Labels = {
                    --              [1] = {
                    --                  Text = "Discovered Projects",
                    --                  TextSize = 18,
                    --                  FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                    --              },
                    --              [2] = {
                    --                  Text = scope:Output(string.format, `{Utils.weight(Utils.transparency("%i", 0), "ExtraBold")} / %i`, availableProjectCount, totalProjectCount),
                    --                  TextSize = 18,
                    --                  FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                    --              },
                    --          },

                    --          [Children] = scope:New "UIFlexItem" {
                    --              FlexMode = Enum.UIFlexMode.Fill,
                    --          },
                    --      },
                    --  } },
                }
            })
        }
    }))
end
