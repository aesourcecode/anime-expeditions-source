local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    UserInfoFromUserID = require(Package.Components.Processors.UserInfoFromUserID),
    UserThumbnailFromUserID = require(Package.Components.Processors.UserThumbnailFromUserID)
}

type Properties = {
    Player: Fusion.UsedAs<Player?>,
    Response: Fusion.UsedAs<boolean?>,
    CornerRadius: Fusion.UsedAs<UDim>?,

    [any]: any
}

local CORNER_RADIUS = UDim.new(1, 0)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local userId = scope:PropertyOf(props.Player, "UserId")
    local userInfo = scope:UserInfoFromUserID(userId)
    local userThumbnail = scope:UserThumbnailFromUserID(userId)
    local scale = scope:Spring(scope:Value(1), 15, 0.5)

    local hasResponse = scope:IsValid(props.Response, "boolean")
    local iconColor = scope:Fallback(
        scope:Switch(props.Response)({
            [true] = Colors.Green,
            [false] = Colors.Red
        }),
        Colors.Gray
    )

    table.insert(
        scope,
        scope:Observer(props.Response):onChange(function()
            scale:addVelocity(5)
        end)
    )

    return scope:New "Frame" {
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
            local _username = use(userInfo.Username)
            local displayName = use(userInfo.DisplayName)
            local response = use(props.Response)
            local displayResponse

            if response == nil then
                displayResponse = "Voting"
            elseif response then
                displayResponse = "Accepted"
            else
                displayResponse = "Declined"
            end

            return `{displayName} {Utils.transparency(`({displayResponse})`, 0.5)}`
        end),

        [Children] = {
            PlayerIcon = scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 0,
                BackgroundColor3 = Colors.DarkerGray,
                Image = scope:Fallback(userThumbnail, ""),

                [Children] = {
                    props[Children],

                    scope:New "UIScale" {
                        Scale = scale
                    },
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius or CORNER_RADIUS
                    },

                    Icon = scope:Icon_26px({
                        Size = UDim2.fromOffset(26, 26),
                        Position = UDim2.fromScale(0.5, 1),
                        AnchorPoint = Vector2.new(0.5, 0.65),
                        Icon = scope:Fallback(
                            scope:Switch(props.Response)({
                                [true] = Images.Icons_26px.Check,
                                [false] = Images.Icons_26px.Close
                            }),
                            Images.Icons_26px.More
                        ),
                        ImageColor3 = iconColor
                    }),
                    scope:Stroke({
                        Color = scope:Fallback(
                            scope:Switch(props.Response)({
                                [true] = Colors.Green,
                                [false] = Colors.Red
                            }),
                            Colors.DarkGray
                        ),
                        Thickness = 3,
                        Inset = 3,
                        Transparency = 0,
                        CornerRadius = props.CornerRadius or CORNER_RADIUS,
                        ZIndex = -100
                    }),
                    scope:Stroke({
                        Color = Colors.Black,
                        Thickness = 3,
                        Transparency = 0.15,
                        CornerRadius = props.CornerRadius or CORNER_RADIUS,
                        ZIndex = -100,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = props.StrokeGradient
                            }
                        }
                    }),

                    Responding = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasResponse) then
                            return {
                                -- scope:Stroke { Color = Colors.White, Thickness = 3,
                                -- Transparency = 0.75, CornerRadius = props.CornerRadius
                                -- or CORNER_RADIUS, ZIndex = -90,

                                --  [Children] = { scope:GradientShine { Speed = 1,
                                --  Interval = 2, Rotation = 90, }, } },
                                Icon = scope:Icon_26px({
                                    Size = UDim2.fromOffset(26, 26),
                                    Position = UDim2.fromScale(0.5, 1),
                                    AnchorPoint = Vector2.new(0.5, 0.65),
                                    Icon = scope:Fallback(
                                        scope:Switch(props.Response)({
                                            [true] = Images.Icons_26px.Check,
                                            [false] = Images.Icons_26px.Close
                                        }),
                                        Images.Icons_26px.More
                                    ),

                                    [Children] = {
                                        scope:GradientShine({
                                            Speed = 1,
                                            Interval = 2
                                        })
                                    }
                                })
                            }
                        end
                    end),
                    Responded = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Response) ~= nil then
                            return scope:ShineSwipe({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0.5,
                                BackgroundColor3 = iconColor,
                                Lifetime = 1,
                                Rotation = -90,
                                CornerRadius = props.CornerRadius or CORNER_RADIUS,
                                ZIndex = 4
                            })
                        end
                    end)
                }
            }
        }
    }
end
