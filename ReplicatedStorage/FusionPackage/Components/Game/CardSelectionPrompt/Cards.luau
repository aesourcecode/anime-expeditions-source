local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Card = require(Package.Components.Game.CardSelectionPrompt.Card),
    ThrottledCount = require(Package.Components.Processors.ThrottledCount)
}

type Properties = {
    Cards: Fusion.UsedAs<{}>,
    Selections: Fusion.UsedAs<{ any }>,
    RerollAmount: Fusion.UsedAs<number>?,
    Confirmed: Fusion.UsedAs<boolean>,
    PlayerResponses: Fusion.UsedAs<{
        [Player]: any
    }>,

    FastMode: Fusion.UsedAs<boolean>?,
    Scale: Fusion.UsedAs<number>?,
    OnCardSelected: (index: number) -> nil,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local viewportSize = scope:ViewportSize()
    local deviceScale = scope:DeviceScale()
    local cardCount = scope:Length(props.Cards)
    local throttledCount = scope:ThrottledCount(
        cardCount,
        scope:Switch(props.FastMode)({
            Default = 1 / 5,
            [true] = 1 / 15
        }),
        1
    )
    local indexSet = scope:Computed(function(use)
        local cardCount = use(throttledCount) or 0
        return table.create(cardCount, true)
    end)

    local introParameters = {
        Appear = {
            Initial = scope:Switch(props.FastMode)({
                Default = 0,
                [true] = 0.75
            }),
            Speed = scope:Switch(props.FastMode)({
                Default = 12,
                [true] = 30
            })
        },
        Intro = {
            Speed = scope:Switch(props.FastMode)({
                Default = 8,
                [true] = 15
            }),
            Delay = scope:Switch(props.FastMode)({
                Default = 0,
                [true] = 0
            })
        },
        Exit = {
            Speed = scope:Switch(props.FastMode)({
                Default = 8,
                [true] = 15
            }),
            Delay = scope:Switch(props.FastMode)({
                Default = 0.5,
                [true] = 0.25
            })
        }
    }

    -- Animation
    local intro = scope:Intro(introParameters.Intro.Speed, nil, introParameters.Intro.Delay)
    local exitIntro = scope:Intro(introParameters.Exit.Speed, nil, introParameters.Exit.Delay, props.Confirmed)

    return scope:ForPairs(indexSet, function(use, scope: typeof(scope), index: number)
        -- States
        local cardData = scope:KeyOf(props.Cards, index)

        local isSelected = scope:Computed(function(use, scope: typeof(scope))
            local selections = use(props.Selections) or {}
            return table.find(selections, index) ~= nil
        end)
        local votedPlayers = scope:Computed(function(use, scope: typeof(scope))
            local playerResponses = use(props.PlayerResponses) or {}
            local output = {}

            for player, responses in playerResponses do
                if table.find(responses, index) then
                    table.insert(output, player)
                end
            end
            table.sort(output, function(a, b)
                return a.Name < b.Name
            end)
            return output
        end)

        -- Animation
        local appearIntro = scope:Intro(introParameters.Appear.Speed)
        local appearPosition = scope:Computed(function(use, scope: typeof(scope))
            local viewportSize = use(viewportSize) or Vector2.zero
            local deviceScale = use(deviceScale)
            local uiScale = use(props.Scale) or 1
            local height = viewportSize.Y / deviceScale / uiScale
            return UDim2.new(0.5, 0, 0, -height)
        end)
        local idlePosition = scope:Spring(
            scope:Computed(function(use, scope: typeof(scope))
                local cardCount = use(throttledCount)
                local spacing = 1 / cardCount
                return UDim2.fromScale(index * spacing - (spacing / 2), 0.5)
            end),
            12
        )
        local introPosition = scope:Lerp(appearPosition, idlePosition, intro)
        local exitPosition = scope:Computed(function(use, scope: typeof(scope))
            local viewportSize = use(viewportSize) or Vector2.zero
            local deviceScale = use(deviceScale)
            local uiScale = use(props.Scale) or 1
            local height = viewportSize.Y / deviceScale / uiScale
            return if use(isSelected) then UDim2.new(0.5, 0, 0, height) else UDim2.new(0.5, 0, 0, -height)
        end)

        appearIntro:setPosition(peek(introParameters.Appear.Initial))

        -- Pop scale when confirmed
        scope:Observer(props.Confirmed):onChange(function()
            if peek(isSelected) then
                appearIntro:addVelocity(10)
            end
        end)

        return index,
            scope:Card({
                Position = scope:Lerp(introPosition, exitPosition, exitIntro),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Data = cardData,
                RerollAmount = props.RerollAmount,
                Players = votedPlayers,
                Selected = isSelected,
                Confirmed = props.Confirmed,
                Interactable = props.OnCardSelected ~= nil,
                Intro = appearIntro,
                Index = index,

                OnReroll = function()
                    props.OnReroll(peek(index))
                end,
                [OnEvent("Activated")] = props.OnCardSelected and function()
                    props.OnCardSelected(index)
                end,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(0, 1, appearIntro)
                    }
                }
            })
    end)
end
