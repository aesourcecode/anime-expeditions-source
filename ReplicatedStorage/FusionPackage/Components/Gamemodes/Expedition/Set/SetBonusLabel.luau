local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
local Components = {
    Block = require(Package.Components.Base.Block),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    UnitTextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade),
    SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor),
    SetBadge = require(Package.Components.Gamemodes.Expedition.Set.SetBadge)
}

type Properties = Block.Properties & SetProcessor.Properties & {
    SetStates: SetProcessor.State?,
    UpgradeKey: Fusion.UsedAs<string>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local setStates: SetProcessor.State = props.SetStates or scope:SetProcessor(props)
    local upgradeKey = scope:Fallback(props.UpgradeKey, setStates.CurrentBonusKey)
    local upgradeStates = scope:GameUpgradeProcessor({
        Data = scope:KeyOf(Dependencies.Information.GameUpgradesInfo.CardSetBonuses, upgradeKey)
    })

    return scope:Block(Utils.merge(props, {
        [Children] = {
            scope:SetBadge({
                -- Set = setStates.Set,
                Set = setStates.NextThreshold
                -- UpgradeCount = setStates.NextThreshold,
            }),
            scope:DarkGrayBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = upgradeStates.FormattedDescription,
                        TextSize = 18,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        Processors = TextProcessors.Unit
                    })
                },

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
