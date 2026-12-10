local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}
type Properties = {
    [any]: any
}
local persistentState = {
    SelectedPage = "Game"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local state = scope:Value(persistentState)
    local selectedPage = scope:KeyOf(state, "SelectedPage")
    local pageModule = scope:ChildOf(script, selectedPage)

    local pages = scope:Switch(Shared.GameStates.Gamemode)({
        Default = { "Game", "Units", "Enemies", "Modifiers", "Maps" },
        Lobby = { "Game" }
    })

    -- Styling
    local gradient = scope:Switch(selectedPage)({
        Game = Colors.Gradients.Play,
        Units = Colors.Gradients.UnitInventory,
        Enemies = Colors.Gradients.BrightRed,
        Modifiers = Colors.Gradients.Guild,
        Maps = Colors.Gradients.BrightBlue
    })

    return scope:Menu({
        Size = Constants.Size.Menu + UDim2.fromOffset(240, 40),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = selectedPage,
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,
        OnClose = function()
            Actions.ToggleMenu("SandboxControls", false)
        end,

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            Left = scope:StyledBlock({
                Size = UDim2.new(0, 240, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 6),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:ForPairs(pages, function(use, scope: typeof(scope), index: number, page: string)
                        local isSelected = scope:IsEqual(selectedPage, page)

                        return index,
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 56),
                                Text = page,
                                TextSize = 24,
                                Gradient = scope:Switch(isSelected)({
                                    [true] = gradient,
                                    [false] = Colors.Gradients.DarkGrey
                                }),
                                TextTransparency = scope:Switch(isSelected)({
                                    [true] = 0,
                                    [false] = 0.25
                                }),
                                Outlined = isSelected,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    persistentState.SelectedPage = page
                                    state:set(persistentState)
                                end
                            })
                    end)
                },
                Styling = {
                    scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        BackgroundTransparency = 0.5,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0, 1)
                    })
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.None
                }
            }),
            Right = scope:Computed(function(use, scope: typeof(scope))
                local pageModule = use(pageModule)
                if not pageModule then
                    return
                end

                local success, result = pcall(require, pageModule)
                if not result then
                    warn(result)
                    return
                end

                local constructor = result
                local success, result = pcall(
                    constructor,
                    scope,
                    Utils.merge(props, {
                        Gradient = gradient,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                )
                if success then
                    return result
                else
                    warn(result)
                end
            end)
        }
    })
end
