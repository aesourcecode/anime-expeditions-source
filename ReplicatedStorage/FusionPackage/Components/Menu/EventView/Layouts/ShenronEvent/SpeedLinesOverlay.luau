local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseImage = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    BaseImage = BaseImage
}

local DefaultProperties: BaseImage.Properties = {
    Size = UDim2.fromScale(1, 1),
    Image = "rbxassetid://129651718799650",
    ImageTransparency = 0.9,
    ImageWidth = 256,
    ImageHeight = 256,
    ScaleType = Enum.ScaleType.Stretch
}

return function(scope: Fusion.Scope, props: BaseImage.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:ForPairs({ 1, 2, 3, 4 }, function(use, scope: typeof(scope), index: number)
                local x, y = (index + 1) % 2, (index - 1) // 2

                return index,
                    scope:BaseImage(Utils.merge(
                        props,
                        {
                            Size = UDim2.fromScale(0.5, 0.5),
                            Position = UDim2.fromScale(x, y),
                            AnchorPoint = Vector2.new(x, y),
                            MirrorXAxis = x % 2 == 1,
                            MirrorYAxis = index > 2
                        } :: BaseImage.Properties
                    ))
            end)
        }
    }))
end
