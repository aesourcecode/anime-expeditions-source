local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    PlayerMenuButton = require(Package.Components.HUD.PlayerList.PlayerMenuButton)
}

export type Properties = StyledBlock.Properties & {
    Actions: Fusion.UsedAs<{ string }>?,
    ButtonHeight: number?,
    OnActionActivated: (action: string) -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(240, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Position = UDim2.new(0, 0, 1, 8),
    AnchorPoint = Vector2.new(0, 0),
    BackgroundTransparency = 0.08,
    BackgroundColor3 = Colors.RobloxBlack,
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 2),
    CornerRadius = UDim.new(0, 6),
    ButtonHeight = 56
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local actions = scope:Fallback(props.Actions, {})
    local actionCount = scope:Length(actions)

    -- Styling
    local intro = scope:Intro(45)
    local _deviceScale = scope:DeviceScale()
    local viewportSize = scope:ViewportSize()
    local size = scope:Computed(function(use, scope: typeof(scope))
        local intro = use(intro)
        local viewportSize = use(viewportSize) or Vector2.one
        local actionCount = use(actionCount) or 0
        local buttonHeight = props.ButtonHeight or DefaultProperties.ButtonHeight

        local maxHeight = math.round(viewportSize.Y / 2)
        local contentHeight = actionCount * buttonHeight
        local clampedHeight = math.min(contentHeight, maxHeight)
        return UDim2.new(1, 0, 0, math.round(clampedHeight * intro))
    end)

    -- Functions
    local function onActionActivated(action: string)
        props.OnActionActivated(action)
    end

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {
            props.Content,

            scope:DarkGrayScrollingFrame({
                Size = size,
                UIScale = 1,
                BackgroundTransparency = 1,
                StrokeTransparency = 1,
                ScrollBarBackgroundColor3 = Colors.Black,
                ScrollBarBackgroundTransparency = 0.5,
                ScrollBarImageColor3 = Colors.Gray,
                ScrollBarThickness = 4,
                Padding = UDim.new(),
                PaddingTop = UDim.new(),
                PaddingBottom = UDim.new(),
                PaddingLeft = UDim.new(),
                PaddingRight = UDim.new(),
                Intro = 1,

                Content = {
                    scope:ForPairs(scope:StableKeys(actions), function(use, scope: typeof(scope), index: number)
                        local action = scope:KeyOf(actions, index)
                        local isRounded = index == 1 or scope:IsEqual(index, actionCount)

                        return index,
                            scope:PlayerMenuButton({
                                Action = action,
                                LayoutOrder = index,
                                CornerRadius = UDim.new(),
                                CornerPosition = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    onActionActivated(peek(action))
                                end
                            })
                    end)
                }
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }
        }
    }))
end
