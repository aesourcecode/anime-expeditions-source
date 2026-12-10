local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    Parent: Fusion.Child,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local deviceScale = scope:DeviceScale()
    local textSize = scope:Computed(function(use, scope: typeof(scope))
        return 28 * use(deviceScale)
    end)

    return scope:New "Frame" {
        Size = UDim2.fromScale(1.2, 1.2),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = props.Parent,

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0.01, 0),
                Wraps = true
            },
            scope:ForPairs(table.create(400, true), function(use, scope: typeof(scope), index: number)
                return index,
                    scope:Block({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,

                        [Children] = {
                            Name = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = Players.LocalPlayer.Name,
                                TextTransparency = 0.9,
                                StrokeTransparency = 0.95,
                                TextSize = textSize,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                            }),
                            UserId = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = Players.LocalPlayer.UserId,
                                TextTransparency = 0.85,
                                StrokeTransparency = 0.95,
                                TextSize = textSize,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 10
                            })
                        }
                    })
            end)
        }
    }
end
