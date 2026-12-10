local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    TitleProcessor = require(Package.Components.Processors.Asset.Title)
}
export type Properties = TitleProcessor.Properties & {
    TitleStates: TitleProcessor.State?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(64, 64),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)

    return scope:Frame(Utils.merge(props, {
        AutomaticSize = Enum.AutomaticSize.None,

        [Children] = {
            props[Children],

            scope:Image({
                Size = UDim2.new(1, 4, 1, 4),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = scope:Fallback(titleStates.Decal, ""),
                ImageColor3 = Colors.Black,

                [Children] = scope:Image({
                    Size = UDim2.new(1, -4, 1, -4),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Image = scope:Fallback(titleStates.Decal, "")
                })
            })
        }
    }))
end
