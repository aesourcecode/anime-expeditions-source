local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {}

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Images: Fusion.UsedAs<{ string }>?,
    Framerate: Fusion.UsedAs<number>?,
    Looped: Fusion.UsedAs<boolean>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    StartTime: Fusion.UsedAs<number>?,
    Delay: number?,
    Cleanup: boolean?,
    Parent: Fusion.Child?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local imageIndex = scope:Value(1)
    local isVisible = scope:Value(false)
    local imageCount = scope:Length(props.Images)
    local thread

    local imageTable = scope:Computed(function(use, scope: typeof(scope))
        local imageCount = use(imageCount)
        return table.create(imageCount, true)
    end)

    local function startFlipbook(startTime: number?)
        if thread then
            pcall(task.cancel, thread)
            thread = nil
        end

        if startTime then
            thread = task.defer(function()
                local delayTime = peek(props.Delay) or 0

                task.wait(delayTime)

                local startTime = os.clock()
                isVisible:set(true)

                while true do
                    local framerate = peek(props.Framerate) or 1 / 15
                    local imageCount = peek(imageCount)

                    task.wait(framerate / 4)

                    local loopSize = imageCount * framerate
                    local now = os.clock()
                    local alpha = now - startTime
                    local i = math.floor((alpha % loopSize) / framerate) + 1
                    imageIndex:set(i)

                    if not peek(props.Looped) and i == imageCount - 1 then
                        break
                    end
                end

                isVisible:set(false)
                thread = nil

                if props.Cleanup then
                    scope:doCleanup()
                end
            end)
        end
    end
    if props.StartTime then
        scope:Observer(props.StartTime):onBind(function()
            startFlipbook(peek(props.StartTime))
        end)
    else
        startFlipbook(os.clock())
    end

    table.insert(scope, function()
        if thread then
            pcall(task.cancel, thread)
        end
    end)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Visible = isVisible,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:ForPairs(imageTable, function(use, scope: typeof(scope), index: number)
                local isShown = scope:IsEqual(index, imageIndex)

                return index,
                    scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(scope:KeyOf(props.Images, index), ""),
                        ImageTransparency = scope:Switch(isShown)({
                            [false] = 0.99,
                            [true] = props.ImageTransparency or 0
                        }),
                        ImageColor3 = props.ImageColor3,
                        ScaleType = Enum.ScaleType.Fit,
                        SizeConstraint = props.SizeConstraint,
                        ZIndex = index,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = props.Gradient,
                                Rotation = props.GradientRotation
                            }
                        }
                    }
            end)
        }
    }
end
