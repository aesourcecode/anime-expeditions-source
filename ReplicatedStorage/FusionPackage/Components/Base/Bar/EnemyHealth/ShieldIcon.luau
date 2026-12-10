local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle)
}
local Parameters = {
    ShieldImage = "rbxassetid://134972281307212"
}

type Properties = {
    Shield: Fusion.UsedAs<number>,
    Detailed: Fusion.UsedAs<boolean>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local spring = scope:Spring(scope:Value(0), 15)
    local lastShield = peek(props.Shield) or 0
    local component = scope:Value()
    local effectScope: typeof(scope)

    local hasShield = scope:Computed(function(use, scope: typeof(scope))
        local shield = use(props.Shield) or 0
        return shield > 0
    end)

    table.insert(
        scope,
        scope:Observer(props.Shield):onChange(function()
            if not peek(props.Detailed) then
                return
            end

            local newShield = peek(props.Shield) or 0
            if newShield > lastShield then
                spring:setPosition(1)
            else
                spring:setPosition(-1)
            end
            lastShield = newShield
        end)
    )
    table.insert(
        scope,
        scope:Observer(hasShield):onChange(function()
            if not peek(props.Detailed) then
                return
            end
            if not peek(hasShield) then
                if effectScope then
                    effectScope:doCleanup()
                end

                effectScope = innerScope(scope, Fusion, State, Components)

                local intro = effectScope:Intro(15)
                effectScope:New "ImageLabel" {
                    Size = effectScope:Lerp(UDim2.fromOffset(64, 64), UDim2.fromOffset(96, 96), intro),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Image = Parameters.ShieldImage,
                    ImageColor3 = effectScope:Lerp(Colors.ShieldBlue, Colors.Black, intro),
                    ImageTransparency = intro,
                    ScaleType = Enum.ScaleType.Fit,
                    Parent = component
                }
                table.insert(
                    effectScope,
                    task.delay(0.4, function()
                        effectScope:doCleanup()
                        effectScope = nil
                    end)
                )
            end
        end)
    )

    return component:set(scope:New "Frame" {
        Size = props.Size or UDim2.fromOffset(64, 64),
        Position = props.Position or UDim2.new(1, 0, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            Shield = scope:Computed(function(use, scope: typeof(scope))
                if use(hasShield) then
                    return {
                        Icon = scope:New "ImageLabel" {
                            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(80 / 64, 80 / 64), spring),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            Image = Parameters.ShieldImage,
                            ImageColor3 = scope:Lerp(Colors.ShieldBlue, Colors.ShieldBrightBlue, spring),
                            ScaleType = Enum.ScaleType.Fit
                        },
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            if use(props.Detailed) then
                                return scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 28 / 64),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Text = props.Shield,
                                    TextScaled = true,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    TextYAlignment = Enum.TextYAlignment.Center,
                                    RichText = false,
                                    ZIndex = 10
                                })
                            end
                        end)
                    }
                end
            end)
        }
    })
end
