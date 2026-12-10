local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block)
}

type Properties = StyledTextLabel.Properties & {
    BounceHeight: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local startTime = os.clock()
    local osClock = scope:OsClock(1 / 45)

    local characters = scope:Computed(function(use)
        local text = use(props.Text) or ""
        local output = {}

        for index = 1, string.len(text) do
            output[index] = string.sub(text, index, index)
        end
        return output
    end)

    local function getBouncePosition(use, offset)
        local bounceHeight = use(props.BounceHeight) or 16
        local osClock = use(osClock)
        local elapsed = osClock - startTime + offset
        local alpha = math.sin(math.clamp(elapsed % 1, 0, 1) * math.pi)
        return UDim2.fromOffset(0, -bounceHeight * alpha)
    end

    return scope:Block(Utils.merge(props, {
        FillDirection = Enum.FillDirection.Horizontal,

        [Children] = {
            props[Children],

            Fill = scope:ForPairs(scope:StableKeys(characters), function(use, scope: typeof(scope), index: number)
                local offset = (index - 1) * 0.1
                local text = scope:TKeyOf(characters, { index }, "")

                return index,
                    scope:StyledTextLabel(Utils.merge(props, {
                        Size = UDim2.new(),
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = text,
                        TextTransparency = 1,
                        StrokeTransparency = 1,
                        ZIndex = -index,

                        [Children] = {
                            scope:Sizeless({
                                [Children] = {
                                    scope:StyledTextLabel(Utils.merge(props, {
                                        Size = UDim2.new(),
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = text,
                                        Position = scope:Computed(function(use)
                                            return getBouncePosition(use, offset)
                                        end),
                                        AnchorPoint = Vector2.zero,
                                        StrokeTransparency = 1,

                                        [Children] = {}
                                    }))
                                }
                            })
                        }
                    }))
            end),
            Shadow = scope:Sizeless({
                ZIndex = -1000,

                [Children] = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,

                    [Children] = {
                        scope:ForPairs(scope:StableKeys(characters), function(use, scope: typeof(scope), index: number)
                            local offset = (index - 1) * 0.1
                            local text = scope:TKeyOf(characters, { index }, "")

                            return index,
                                scope:StyledTextLabel(Utils.merge(props, {
                                    Size = UDim2.new(),
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = text,
                                    TextTransparency = 1,
                                    StrokeTransparency = 1,
                                    ZIndex = -index,

                                    [Children] = {
                                        scope:Sizeless({
                                            [Children] = {
                                                scope:StyledTextLabel(Utils.merge(props, {
                                                    Size = UDim2.new(),
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = text,
                                                    Position = scope:Computed(function(use)
                                                        return getBouncePosition(use, offset)
                                                    end),
                                                    AnchorPoint = Vector2.zero,
                                                    TextTransparency = 1,

                                                    [Children] = {}
                                                }))
                                            }
                                        })
                                    }
                                }))
                        end)
                    }
                })
            })
        }
    }))
end
