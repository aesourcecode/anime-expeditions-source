-- Duckiez pickup toast: "Duckie Found!" over the pinned-quest row of the next Duck Hunt
-- tier, with this map's progress in a second block below so players know when a map has
-- nothing left to find. Sits top-left in the Pinned Objectives column (same 400 width,
-- left-aligned rows) so it never covers the top-centre Start Game vote or game warning
-- banners.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Bar = require(Package.Components.Base.Bar),
    PinnedQuest = require(Package.Components.HUD.PinnedObjectives.Quest),
    QuestDataProcessor = require(Package.Components.Processors.QuestData)
}

export type Properties = {
    -- Ducks found in total after this pickup
    Total: number,
    -- This map's progress after this pickup (the map block is left out without these)
    MapName: string?,
    MapFound: number?,
    MapTotal: number?,
    Parent: Instance?
}

const QUEST_CATEGORY = "CreatorSpotlight"
const GOALS = { 15, 30, 45, 60 }
const MAP_FILL_DELAY = 0.3
const MAP_FILL_TWEEN = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Quest: the first tier still ahead of this total (the last tier once all are
    -- reached)
    local tier = #GOALS
    for index, goal in GOALS do
        if props.Total < goal then
            tier = index
            break
        end
    end
    -- A toast can't be unpinned, so the row's pin button is hidden
    local questStates = Utils.merge(
        scope:QuestDataProcessor({
            Category = QUEST_CATEGORY,
            Quest = `Duckiez{tier}`
        }),
        {
            PinDisabled = true
        }
    )

    -- Styling
    local gradient = Dependencies.Information.Events.CreatorSpotlight.Gradient or Colors.Gradients.Yellow

    local mapProgress
    if props.MapName and props.MapFound and props.MapTotal and props.MapTotal > 0 then
        local mapTotal = props.MapTotal
        local newFound = props.MapFound
        local isMapComplete = newFound >= mapTotal
        -- Starts at the count before this pickup, then fills to the new one once the
        -- toast is up
        local mapFound = scope:Value(math.max(newFound - 1, 0))
        local mapFill = scope:Tween(
            scope:Computed(function(use)
                return math.clamp(use(mapFound) / mapTotal, 0, 1)
            end),
            MAP_FILL_TWEEN
        )
        table.insert(
            scope,
            task.delay(MAP_FILL_DELAY, function()
                mapFound:set(newFound)
            end)
        )

        mapProgress = scope:BlackBlock({
            Name = "MapProgress",
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Gradient = gradient,
            Padding = UDim.new(0, 6),
            LayoutOrder = 10,

            Content = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 10),
                    PaddingBottom = UDim.new(0, 12),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                },
                Header = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,

                    [Fusion.Children] = {
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = `Ducks collected on {Dependencies.Information.Maps:GetMapDisplayName(props.MapName)}`,
                            TextSize = 18,
                            TextTruncate = Enum.TextTruncate.SplitWord,
                            TextXAlignment = Enum.TextXAlignment.Left,

                            [Fusion.Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Computed(function(use)
                                return `{use(mapFound)} / {mapTotal}`
                            end),
                            TextSize = 18,
                            TextXAlignment = Enum.TextXAlignment.Right,
                            LayoutOrder = 10
                        })
                    }
                }),
                Bar = scope:Bar({
                    Size = UDim2.new(1, 0, 0, 10),
                    Progress = mapFill,
                    Divisions = mapTotal,
                    Gradient = gradient,
                    IdleShine = false,
                    UseSpring = false,
                    LayoutOrder = 10
                }),
                Complete = if isMapComplete
                    then scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "All duckiez on this map found!",
                        TextSize = 18,
                        TextGradient = gradient,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 20
                    })
                    else nil
            }
        })
    end

    return scope:Block({
        Name = "DuckiezToast",
        Size = UDim2.fromOffset(400, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.new(0, 16, 0, 120),
        AnchorPoint = Vector2.zero,
        Padding = UDim.new(0, 8),
        Parent = props.Parent,

        [Fusion.Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            Quest = scope:BlackBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Gradient = gradient,
                Padding = UDim.new(0, 4),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 10),
                        PaddingBottom = UDim.new(0, 10),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Duckie Found!",
                        TextSize = 26,
                        TextGradient = gradient,
                        TextXAlignment = Enum.TextXAlignment.Left
                    }),
                    scope:PinnedQuest({
                        QuestStates = questStates,
                        OnUnpin = function() end,
                        LayoutOrder = 10
                    })
                }
            }),
            MapProgress = mapProgress
        }
    })
end
