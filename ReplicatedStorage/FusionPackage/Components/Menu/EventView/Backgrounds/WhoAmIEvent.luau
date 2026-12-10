local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

const DISPLAY_COUNT = 8
local random = Random.new()

local DefaultBackground = require(Package.Components.Menu.EventView.Backgrounds.Default)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    WindVector = require(Package.Components.Decals.WindVector),
    PointerDecal = require(Package.Components.Decals.Pointer),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    Flow = require(Package.Components.Effects.Flow),
    QuantumGlitch = require(Package.Components.Effects.QuantumGlitch),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ThrottledCount = require(Package.Components.Processors.ThrottledCount),
    DefaultBackground = require(Package.Components.Menu.EventView.Backgrounds.Default),
    SpeedLinesOverlay = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.SpeedLinesOverlay),
    DragonBackground = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonBackground)
}

local function generateRandomPositions(count: number, minimumDistance: number, borderPadding: number): { Vector2 }
    local positions = {}
    local minimumDistanceSquared = minimumDistance ^ 2
    local areaSize = Vector2.one

    for _ = 1, count do
        local position: Vector2

        for _ = 1, 10 do
            position = Vector2.new(
                random:NextNumber(borderPadding, areaSize.X - borderPadding),
                random:NextNumber(borderPadding, areaSize.Y - borderPadding)
            )

            local valid = true

            for _, otherPosition in positions do
                local difference = position - otherPosition

                if difference:Dot(difference) < minimumDistanceSquared then
                    valid = false
                    break
                end
            end

            if valid then
                break
            end
        end

        table.insert(positions, position)
    end

    return positions
end

return function(scope: Fusion.Scope, props: DefaultBackground.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)
    local deviceScale = scope:DeviceScale()
    local viewportSize = scope:FullViewportSize()
    local mousePosition = scope:MousePosition()
    local inputPosition = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            local viewportSize = use(viewportSize) or Vector2.one
            local mousePosition = use(mousePosition) or Vector2.zero
            return Vector2.new(mousePosition.X / viewportSize.X - 0.5, mousePosition.Y / viewportSize.Y - 0.5)
        end),
        45
    )

    local gradient = eventStates.Gradient
    local randomPositions = generateRandomPositions(DISPLAY_COUNT, 0.2, 0.1)
    local displayCount = scope:ThrottledCount(DISPLAY_COUNT, 0.1, 2)

    return scope:DefaultBackground(Utils.merge(props, {
        Gradient = gradient,
        GradientTransparency = 0,
        BackgroundTransparency = 0.75,

        Content = {
            scope:DragonBackground({
                BackgroundColor3 = scope:TKeyOf(gradient, { "Keypoints", 2, "Value" }, Colors.Blue)
            }),
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0,
                BackgroundColor3 = Colors.Black,
                ZIndex = 5,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(0.25, 1),
                            NumberSequenceKeypoint.new(0.75, 1),
                            NumberSequenceKeypoint.new(1, 0)
                        }),
                        Rotation = 90
                    }
                }
            },
            scope:Checkered({
                ImageColor3 = Colors.Black,
                ImageTransparency = 0.75,
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.75,
                ZIndex = 10
            }),
            scope:ScreenRays({
                Size = UDim2.new(1, 32, 1, 32),
                Intro = intro,
                Gradient = gradient,
                BackgroundTransparency = 0.75,
                ZIndex = 15,

                [Keys.Parallax] = true
            }),
            scope:Frame({
                Size = UDim2.new(1, 24, 1, 24),
                ZIndex = 7,

                [Keys.Parallax] = true,

                [Children] = {
                    scope:ForPairs(
                        scope:Output(table.create, displayCount, true),
                        function(use, scope: typeof(scope), index: number)
                            local offsetPosition = randomPositions[index]
                            local sizeOffset = random:NextInteger(24, 128)

                            local intro = scope:Intro(25)

                            return index,
                                scope:ThemedBlock({
                                    Size = UDim2.fromOffset(180 + sizeOffset, 60 + sizeOffset),
                                    Position = UDim2.fromScale(offsetPosition.X, offsetPosition.Y),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Theme = eventStates.Frame,
                                    Gradient = eventStates.Gradient,

                                    [Children] = scope:New "UIScale" {
                                        Scale = scope:Lerp(0, deviceScale, intro)
                                    }
                                })
                        end
                    )
                }
            }),
            scope:QuantumGlitch({
                Size = UDim2.fromScale(1, 1),
                Gradient = gradient,
                Count = 12,
                ParticleSize = 32,
                Lifetime = 1.6,
                RiseDistance = 0.1,
                Transparency = 0.5,
                ZIndex = 6
            }),
            scope:QuantumGlitch({
                Size = UDim2.fromScale(1, 1),
                Gradient = gradient,
                Count = 12,
                ParticleSize = 64,
                Lifetime = 1.6,
                RiseDistance = 0.1,
                Transparency = 0.5,
                ZIndex = 6
            })
        }
    }))
end
