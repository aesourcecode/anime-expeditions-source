local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

const DISPLAY_COUNT = 8
local random = Random.new()

local EventProcessor = require(Package.Components.Processors.Event)
local Summer2026EventBackground = require(Package.Components.Menu.EventView.Backgrounds.Summer2026Event)
local Components = {
    Summer2026EventBackground = require(Package.Components.Menu.EventView.Backgrounds.Summer2026Event),
    FishingIndexSlot = require(Package.Components.Fishing.FishingMenu.FishingIndexSlot),
    ThrottledCount = require(Package.Components.Processors.ThrottledCount),
    Frame = require(Package.Components.Base.Frame)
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

local function getRandomFish(): { string }
    local Items = Dependencies.Information.Items
    local random = Random.new()
    local output = {}

    for itemName, itemInfo in Items do
        if itemInfo.SubType ~= "Fish" then
            continue
        end
        table.insert(output, itemName)
    end
    random:Shuffle(output)
    return output
end

return function(scope: Fusion.Scope, props: Summer2026EventBackground.Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local eventStates: EventProcessor.State = props.EventStates
    local fish = getRandomFish()
    local randomPositions = generateRandomPositions(DISPLAY_COUNT, 0.2, 0.1)
    local displayCount = scope:ThrottledCount(DISPLAY_COUNT, 0.1, 2)

    local deviceScale = props.Scale or scope:DeviceScale()

    return scope:Summer2026EventBackground(Utils.merge(props, {
        HasShine = false,

        [Children] = {
            scope:Frame({
                Size = UDim2.new(1, 24, 1, 24),
                ZIndex = -50,

                [Keys.Parallax] = true,

                [Children] = {
                    scope:ForPairs(
                        scope:Output(table.create, displayCount, true),
                        function(use, scope: typeof(scope), index: number)
                            local assetName = fish[index]
                            local offsetPosition = randomPositions[index]
                            local sizeOffset = random:NextInteger(24, 128)

                            local intro = scope:Intro(25)

                            return index,
                                scope:FishingIndexSlot({
                                    Size = UDim2.fromOffset(120 + sizeOffset, 120 + sizeOffset),
                                    Rotation = random:NextInteger(-10, 10),
                                    Position = UDim2.fromScale(offsetPosition.X, offsetPosition.Y),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Asset = assetName,
                                    Theme = "Paper",

                                    [Children] = scope:New "UIScale" {
                                        Scale = scope:Lerp(0, deviceScale, intro)
                                    }
                                })
                        end
                    )
                }
            })
        }
    }))
end
