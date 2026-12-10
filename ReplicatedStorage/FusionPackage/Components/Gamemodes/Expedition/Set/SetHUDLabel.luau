local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor),
    SetBadge = require(Package.Components.Gamemodes.Expedition.Set.SetBadge),
    SetTooltip = require(Package.Components.Gamemodes.Expedition.Set.SetTooltip)
}

type Properties = StyledBlock.Properties & SetProcessor.Properties & {
    SetStates: SetProcessor.State?
}
local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(1, 0),
    Padding = UDim.new(0, 8),
    IsPreviewing = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local setStates: SetProcessor.State = props.SetStates or scope:SetProcessor(props)
    local upgradeArray = scope:Computed(function(use, scope: typeof(scope))
        local setBonuses = use(setStates.SetBonuses) or {}
        local output = {}

        for _, requiredUpgrades in setBonuses do
            table.insert(output, requiredUpgrades)
        end
        table.sort(output)
        return output
    end)

    return scope:StyledBlock(Utils.merge(props, {
        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:SetTooltip({
                SetStates = setStates
            })
        end,

        Content = {
            scope:SetBadge({
                SetStates = setStates
            }),
            scope:Block({
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                [Children] = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = setStates.DisplayName,
                        TextSize = 18,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    }),
                    scope:BlackBlock({
                        Position = UDim2.new(1, 8, 1, 0),
                        AnchorPoint = Vector2.yAxis,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                -- Text = scope:Switch(setStates.IsActive) { Default =
                                -- scope:Output(string.format,
                                -- `%i {Utils.transparency("/ %i", 0.5)}`,
                                -- setStates.UpgradeCount, setStates.NextThreshold),
                                -- [true] = scope:Computed(function(use, scope:
                                -- typeof(scope)) local upgradeArray = use(upgradeArray)
                                -- local currentThreshold =
                                -- use(setStates.CurrentThreshold) local output = ""

                                --      for _, requiredUpgrades in upgradeArray do
                                --          if output ~= "" then
                                --              output ..= " / "
                                --          end
                                --          if requiredUpgrades == currentThreshold then
                                --              output ..= Utils.transparency(requiredUpgrades, 0)
                                --          else
                                --              output ..= requiredUpgrades
                                --          end
                                --      end
                                --      return output
                                --  end) },

                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local upgradeCount = use(setStates.UpgradeCount) or 0
                                    local nextThreshold = use(setStates.NextThreshold)
                                    local currentThreshold = use(setStates.CurrentThreshold)

                                    return `{upgradeCount} {Utils.transparency(`/ {nextThreshold}`, 0.5)}`
                                end),

                                TextSize = 18,
                                TextTransparency = 0.5,
                                StrokeTransparency = 0.5,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                            })
                        }
                    })
                }
            })
        },
        Styling = {}
    }))
end
