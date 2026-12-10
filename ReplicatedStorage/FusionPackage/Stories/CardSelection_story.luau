local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require("./ui-labs")
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped

local Components = {
    CardSelectionPrompt = require(Package.Components.Game.CardSelectionPrompt),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local function getCardStyles()
    local modules = Package.Components.Game.CardSelectionPrompt.Styling:GetChildren()
    local output = {}

    for _, module in modules do
        table.insert(output, module.Name)
    end
    table.sort(output)
    table.insert(output, 1, "None")
    return output
end
local function getCardPools()
    local modules = ReplicatedStorage.Shared.Information.GameUpgradesInfo.Cards:GetChildren()
    local output = {}

    for _, module in modules do
        table.insert(output, module.Name)
    end
    table.sort(output)
    return output
end
local function getCards(poolName: string)
    local cardPool = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo.Cards[poolName])
    local cards, possibleCards = {}, {}

    for _, cardInfo in cardPool do
        table.insert(possibleCards, table.clone(cardInfo))
    end
    Random.new():Shuffle(possibleCards)
    table.move(possibleCards, 1, 3, 1, cards)

    table.insert(cards, cardPool.Economy1)

    return cards
end
local function getAnvilCards()
    local cards = Dependencies.Information.Expeditions.StatAnvils:Roll(3)
    for i, v in cards do
        if i == 2 then
            v.Rarity = "Rainbow"
        end
    end
    return cards
end
local function setCardStyle(cards: {}, cardStyle: string)
    if cardStyle ~= "None" then
        for index, cardInfo in cards do
            cards[index] = table.clone(cardInfo)
            cards[index].CardStyle = cardStyle
        end
    end
    return cards
end

local story = {}
story.fusion = Fusion

story.controls = {
    ["Card Style"] = UILabs.Choose(getCardStyles(), 1),
    ["Card Pool"] = UILabs.Choose(getCardPools(), 1)
}

story.story = function(props)
    local scope = scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local gameTime = scope:Value(0)
            local isFastModeEnabled = scope:Value(false)
            local currentPrompt

            Dependencies.MapState = {
                Upgrades = { "FollowUp3", "Economy1", "DOT1", "ElementTerra2", "ElementLight2" }
            }
            Dependencies.GameState = {
                GameTime = gameTime,
                Cards = {
                    Economy1 = {
                        Stack = 1
                    }
                }
            }

            local function promptCards(cards)
                local result = scope:Value()
                local responses = scope:Value({})
                local rerollsUsed = scope:Value(0)
                local cardState = scope:Value(cards)

                setCardStyle(cards, peek(props.controls["Card Style"]))

                return scope:CardSelectionPrompt({
                    Title = "Level 1 Reward",
                    Text = "Select an upgrade!",
                    Cards = cardState,
                    PlayerResponses = responses,
                    Result = result,
                    SelectionAmount = 1,
                    RerollAmount = 5,
                    UsedRerolls = {
                        [Players.LocalPlayer] = rerollsUsed
                    },
                    FastMode = isFastModeEnabled,
                    EndTime = peek(gameTime) + 10,

                    OnResponse = function(response)
                        local currentResponses = peek(responses)
                        currentResponses[Players.LocalPlayer] = response
                        currentResponses[Players:GetPlayers()[2]] = response
                        responses:set(currentResponses)

                        task.delay(1, function()
                            result:set(response)
                        end)
                    end,
                    OnReroll = function(cardIndex: number)
                        cards[cardIndex] = getCards(peek(props.controls["Card Pool"]))[1]
                        cardState:set(cards)
                        rerollsUsed:set(peek(rerollsUsed) + 1)
                    end
                })
            end
            scope:Observer(props.controls["Card Pool"]):onBind(function()
                if currentPrompt then
                    currentPrompt:doCleanup()
                    currentPrompt = nil
                end

                currentPrompt = promptCards(getCards(peek(props.controls["Card Pool"])))
            end)

            table.insert(
                scope,
                task.spawn(function()
                    while true do
                        task.wait(1)
                        gameTime:set(peek(gameTime) + 1)
                    end
                end)
            )

            scope:PrimaryButton({
                Size = UDim2.fromOffset(240, 56),
                Position = UDim2.fromScale(0.5, 0.4),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = "Test Anvil",
                Parent = props.target,

                [OnEvent("Activated")] = function()
                    promptCards(getAnvilCards())
                end
            })
            scope:PrimaryButton({
                Size = UDim2.fromOffset(240, 56),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = "Test Cards",
                Parent = props.target,

                [OnEvent("Activated")] = function()
                    promptCards(getCards(peek(props.controls["Card Pool"])))
                end
            })
            scope:PrimaryButton({
                Size = UDim2.fromOffset(240, 56),
                Position = UDim2.fromScale(0.5, 0.6),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local isFastModeEnabled = use(isFastModeEnabled)
                    return `Fast Mode: {isFastModeEnabled}`
                end),
                Parent = props.target,

                [OnEvent("Activated")] = function()
                    isFastModeEnabled:set(not peek(isFastModeEnabled))
                end
            })

            scope:TooltipController({})
        end)
    )

    return function()
        scope:doCleanup()
    end
end

return story
