local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    ControlLabel = require(Package.Components.Game.SandboxControls.ControlLabel)
}

type Properties = Block.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal
}
local persistentData = {
    SelectedPage = "SandboxSpawnEnemy"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local state = scope:Value(persistentData)
    local selectedPage = scope:KeyOf(state, "SelectedPage")
    local pageModule = scope:ChildOf(script, selectedPage)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Left = scope:StyledBlock({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.X,
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8)
                    },
                    scope:ForPairs(
                        { "SandboxSpawnEnemy", "SandboxEnemyControls" },
                        function(use, scope: typeof(scope), index: number, page: string)
                            return index,
                                scope:DarkGrayButton({
                                    Size = UDim2.fromOffset(64, 64),
                                    Icon = scope:Switch(page)({
                                        SandboxSpawnEnemy = Images.Icons_26px.Person,
                                        SandboxEnemyControls = Images.Icons_26px.Settings
                                    }),
                                    Selected = scope:IsEqual(selectedPage, page),
                                    Gradient = props.Gradient,
                                    LayoutOrder = index,

                                    [Keys.Tooltip] = scope:Switch(page)({
                                        SandboxSpawnEnemy = "Spawn Enemies",
                                        SandboxEnemyControls = "Enemy Controls"
                                    }),
                                    [Keys.TooltipPosition] = Vector2.new(1, 0.5),

                                    [OnEvent("Activated")] = function()
                                        persistentData.SelectedPage = page
                                        state:set(persistentData)
                                    end
                                })
                        end
                    )
                },
                Styling = scope:RoundFrame({
                    BackgroundColor3 = Colors.DarkerGray,
                    CornerRadius = Constants.CornerRadius.Menu,
                    CornerPosition = Vector2.new(1, 1),

                    [Children] = scope:New "UIGradient" {
                        Transparency = NumberSequence.new(0.5, 0),
                        Rotation = 90
                    }
                })
            }),
            Right = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:Construct(
                        pageModule,
                        Utils.merge(props, {
                            [Children] = {}
                        })
                    )
                }
            })
        }
    }))
end
