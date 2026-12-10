local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local DragonSecondaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonSecondaryButton)
local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    DragonPrimaryText = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryText),
    DragonHighlight1Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight1Text),
    DragonHighlight2Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight2Text),
    DragonTextBanner = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTextBanner),
    DragonOutlinedLabel = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonOutlinedLabel),
    DragonShine = require(Package.Components.Effects.DragonShine),
    DragonPrimaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryButton),
    DragonSecondaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonSecondaryButton),
    DragonWishQuest = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonWishQuest),
    GuessUnitPrompt = require(Package.Components.Menu.EventView.Layouts.GuessUnitEvent.GuessUnitPrompt)
}

type Properties = DragonSecondaryButton.Properties & {
    Difficulty: Fusion.UsedAs<"Normal" | "Hard">?,
    EventStates: EventProcessor.State,

    OnRetry: () -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    HideDecalCenter = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local eventStates = props.EventStates
    local difficultyParams = scope:TKeyOf(eventStates.Info, { "Difficulties", props.Difficulty }, {})
    local rewards = scope:TKeyOf(difficultyParams, { "Rewards" }, {})

    local osTime = scope:ServerTime()
    local resetInterval = scope:KeyOf(eventStates.Info, "ResetInterval")

    local isAvailable = scope:Computed(function(use)
        local eventInfo = use(eventStates.Info) or {}
        if eventInfo.IsDifficultyAvailable then
            local playerData = use(Dependencies.PlayerData)
            local difficulty = use(props.Difficulty)
            local osTime = use(osTime)
            return eventInfo:IsDifficultyAvailable(playerData, osTime, difficulty)
        end
    end)
    local canRetry = scope:Computed(function(use)
        local eventInfo = use(eventStates.Info) or {}
        if eventInfo.CanRetryDifficulty then
            local playerData = use(Dependencies.PlayerData)
            local difficulty = use(props.Difficulty)
            local osTime = use(osTime)
            return eventInfo:CanRetryDifficulty(playerData, osTime, difficulty)
        end
    end)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, 25, 1)
    local _intro = scope:Intro(6)

    local primaryColor = scope:Switch(props.Difficulty)({
        Default = Colors.DragonSecondaryOrange,
        Hard = Colors.DragonOrange
    })
    local units = scope:Switch(props.Difficulty)({
        Default = { "GokuSS1", "Goku", "Trunks" },
        Hard = { "Megumi", "GokuSS1", "Goku" }
    })
    local positions = {
        CFrame.new(-3, 1, 0),
        CFrame.new(0, 0.5, 0),
        CFrame.new(3, 1, 0)
    }

    -- Functions

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            props[Children],

            button:set(scope:DragonSecondaryButton(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,
                Disabled = scope:Not(isAvailable),
                ImageColor3 = primaryColor,

                Styling = {
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 16),
                        ZIndex = 100,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingBottom = UDim.new(0, 24),
                                PaddingRight = UDim.new(0, 32),
                                PaddingLeft = UDim.new(0, 32)
                            },
                            Tip = scope:Computed(function(use, scope: typeof(scope))
                                if use(props.Difficulty) ~= "Hard" then
                                    return
                                end

                                return scope:DragonOutlinedLabel({
                                    Text = "Clears Normal mode as well!",
                                    Icon = Images.Icons_26px.Notification
                                })
                            end),
                            Text = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                LayoutOrder = 10,
                                ZIndex = 10,

                                [Children] = {
                                    Title = scope:DragonHighlight1Text({
                                        Text = scope:Output(string.format, "%s Mode", props.Difficulty),
                                        TextSize = 64
                                    }),
                                    Description = scope:DragonPrimaryText({
                                        Text = scope:Switch(props.Difficulty)({
                                            Default = "Units || 4 Rounds",
                                            Hard = "Units, Skins, Shinies || 6 Rounds"
                                        }),
                                        TextSize = 32,
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            Rewards = scope:ThemedBlock({
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),
                                Theme = "Ink",
                                LayoutOrder = 20,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 24),
                                        PaddingLeft = UDim.new(0, 24)
                                    },
                                    scope:ForPairs(rewards, function(
                                        use,
                                        scope: typeof(scope),
                                        index: number,
                                        rewardEntry: Types.RewardEntry
                                    )
                                        return index,
                                            scope:RewardSlot({
                                                Size = UDim2.fromOffset(88, 88),
                                                RewardEntry = rewardEntry,
                                                LayoutOrder = index,

                                                [Children] = scope:New "UIScale" {
                                                    Scale = 72 / 88
                                                }
                                            })
                                    end)
                                }
                            })
                        }
                    }),
                    Models = {
                        scope:ForPairs(units, function(use, scope: typeof(scope), index: number, unitName: string)
                            local unitStates = scope:UnitProcessor({ Asset = unitName })

                            return index,
                                scope:ModelDisplay({
                                    Size = if index == 2
                                        then scope:Lerp(
                                            UDim2.fromScale(1, 1),
                                            UDim2.new(1, 48, 1, 48),
                                            buttonStates.Spring
                                        )
                                        else UDim2.fromScale(1, 1),
                                    Position = UDim2.fromScale(0.5, 1),
                                    AnchorPoint = Vector2.new(0.5, 1),
                                    Model = unitStates.Model,
                                    ModelOffset = unitStates.ViewportOffset,
                                    ImageColor3 = if index == 2
                                        then scope:Lerp(Colors.Black, Colors.White, buttonStates.HoverSpring)
                                        else Colors.Black,
                                    ImageTransparency = if index == 2 then 0 else 0.25,
                                    ShadowTransparency = if index == 2
                                        then scope:Lerp(1, 0, buttonStates.HoverSpring)
                                        else 1,
                                    GradientTransparency = if index == 2 then NumberSequence.new(0) else nil,
                                    CameraDistance = if index == 2 then 10 else 14,
                                    CameraOffset = positions[index],
                                    ZIndex = if index == 2 then 15 else 5
                                })
                        end)
                    }
                }
            }))),

            ResetTimer = scope:DragonOutlinedLabel({
                Position = UDim2.fromOffset(24, 24),
                Text = scope:Computed(function(use)
                    local resetInterval = use(resetInterval) or 0
                    local osTime = use(osTime)
                    local timeUntilReset = resetInterval - (osTime % resetInterval)
                    local formattedTime = Utils.formatTime(timeUntilReset, 2, "Short")
                    return `Resets in {formattedTime}`
                end),
                Icon = Images.Icons_26px.Clock,
                BackgroundColor3 = Colors.PlacementRed,
                ZIndex = 500
            }),

            Disabled = scope:Computed(function(use, scope: typeof(scope))
                if use(isAvailable) then
                    return
                end

                return {
                    Shadow = scope:DragonSecondaryButton({
                        Size = UDim2.fromScale(1, 1),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = 0.25,
                        HideDecalCenter = true,
                        Interactable = false,
                        ZIndex = 200
                    }),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        ZIndex = 300,

                        [Children] = {
                            scope:DragonHighlight2Text({
                                Size = UDim2.fromOffset(0, 48),
                                AutomaticSize = Enum.AutomaticSize.X,
                                Text = scope:Switch(canRetry)({
                                    Default = "COMPLETED!",
                                    [true] = "FAILED!"
                                }),
                                TextSize = 64
                            }),
                            Description = scope:DragonPrimaryText({
                                Text = scope:Computed(function(use)
                                    local resetInterval = use(resetInterval) or 0
                                    local osTime = use(osTime)
                                    local timeUntilReset = resetInterval - (osTime % resetInterval)
                                    local formattedTime = Utils.formatTimeHMS(timeUntilReset)
                                    return `Available in {formattedTime}!`
                                end),
                                TextSize = 32,
                                LayoutOrder = 10
                            }),

                            Retry = scope:Computed(function(use, scope: typeof(scope))
                                if not use(canRetry) then
                                    return
                                end

                                local retryCost = scope:TKeyOf(difficultyParams, { "RetryCost", 1 })
                                local currency = scope:TKeyOf(retryCost, { "Asset" }, "Gold")
                                local amount = scope:TKeyOf(retryCost, { "Amount" }, 1)

                                return {
                                    Padding = scope:Frame({
                                        Size = UDim2.fromOffset(0, 24),
                                        LayoutOrder = 15
                                    }),
                                    scope:BuyButton({
                                        Size = UDim2.fromOffset(280, 64),
                                        BuyText = "Retry",
                                        TextSize = 24,
                                        Currency = currency,
                                        Price = amount,
                                        Gradient = eventStates.Gradient,
                                        PaddingLeft = UDim.new(0, 32),
                                        PaddingRight = UDim.new(0, 32),
                                        ButtonComponent = Components.DragonPrimaryButton,
                                        LayoutOrder = 20,

                                        [OnEvent("Activated")] = props.OnRetry
                                    })
                                }
                            end)
                        }
                    })
                }
            end)
        }
    }))
end
