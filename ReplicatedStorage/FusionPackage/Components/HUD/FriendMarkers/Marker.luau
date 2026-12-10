local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    UserThumbnailFromUserID = require(Package.Components.Processors.UserThumbnailFromUserID)
}

export type Properties = {
    UserId: number,
    DisplayName: Fusion.UsedAs<string>,
    Scale: Fusion.UsedAs<number>
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, Components)

    -- Styling
    local thumbnail = scope:UserThumbnailFromUserID(props.UserId, Enum.ThumbnailSize.Size100x100)
    local cornerRadius = UDim.new(1, 0)
    local pointer = scope:New "Frame" {
        Name = "Direction",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,

        [Children] = {
            Outline = scope:New "ImageLabel" {
                Size = UDim2.fromOffset(16, 16),
                Position = UDim2.new(0.5, 24, 0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = Images.Icons_26px.RightArrow,
                ImageColor3 = Colors.Black,
                ImageTransparency = 0.35,
                ZIndex = 1
            },
            Arrow = scope:New "ImageLabel" {
                Size = UDim2.fromOffset(12, 12),
                Position = UDim2.new(0.5, 24, 0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = Images.Icons_26px.RightArrow,
                ImageColor3 = Colors.White,
                ImageTransparency = 0.4,
                ZIndex = 2
            }
        }
    }

    local marker = scope:New "Frame" {
        Name = `Friend_{props.UserId}`,
        Size = UDim2.fromOffset(32, 32),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Visible = false,
        Active = false,
        Selectable = false,

        [Keys.Tooltip] = props.DisplayName,

        [Children] = {
            pointer,
            scope:New "UIScale" {
                Scale = props.Scale
            },
            Portrait = scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray,
                BackgroundTransparency = 0.2,
                Image = thumbnail,
                ImageTransparency = 0.2,
                ZIndex = 2,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = cornerRadius
                    },
                    scope:Stroke({
                        Color = Colors.Black,
                        Thickness = 2,
                        Transparency = 0.35,
                        Inset = -2,
                        CornerRadius = cornerRadius
                    }),
                    scope:Stroke({
                        Color = Colors.White,
                        Thickness = 2,
                        Transparency = 0.55,
                        CornerRadius = cornerRadius
                    })
                }
            }
        }
    }

    return marker, pointer
end
