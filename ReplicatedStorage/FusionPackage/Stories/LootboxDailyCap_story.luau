local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local LootboxRewards = require(ReplicatedStorage.Shared.LootboxRewards)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    LootboxRewardsProcessor = require(Package.Components.Processors.LootboxRewards),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Isolated fixtures: no inventory changes or network actions.
    local timestamp = scope:Value(172799)
    local dailyData = scope:Value({ ResetKey = 1, Counts = { ["1:TraitReroll"] = 1 } })
    local rewards = scope:LootboxRewardsProcessor({
        Asset = "DailyCapPreview",
        Rewards = {
            { Asset = "TraitReroll", Amount = 10, Chance = 20, DailyCap = 2, DailyCapReplacement = "Gold" },
            { Asset = "Gold", Amount = 500, Chance = 30 },
            { Asset = "Gold", Amount = 1000, Chance = 50 }
        },
        DailyData = dailyData,
        Timestamp = timestamp
    })

    -- Callbacks
    local function setProgress(progress: number)
        timestamp:set(172799)
        dailyData:set({ ResetKey = 1, Counts = { ["1:TraitReroll"] = progress } })
    end
    local function simulateDrop()
        local data = peek(dailyData)
        local resetKey = LootboxRewards.GetResetKey(peek(timestamp))
        local progress = if data.ResetKey == resetKey then data.Counts["1:TraitReroll"] or 0 else 0
        dailyData:set({ ResetKey = resetKey, Counts = { ["1:TraitReroll"] = math.min(progress + 1, 2) } })
    end

    scope:Block({
        Name = "LootboxDailyCapStory",
        Size = UDim2.fromOffset(760, 0),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Padding = UDim.new(0, 16),
        BackgroundColor3 = Colors.DarkerGray,
        BackgroundTransparency = 0,
        Parent = target,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 24),
                PaddingBottom = UDim.new(0, 24),
                PaddingLeft = UDim.new(0, 24),
                PaddingRight = UDim.new(0, 24)
            },
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Reward Box Daily Caps",
                TextSize = 26,
                LayoutOrder = 1
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "The capped row keeps its 20% chance and uses the first Gold reward.",
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                TextSize = 16,
                TextWrapped = true,
                LayoutOrder = 2
            }),
            scope:Block({
                Size = UDim2.fromScale(1, 0),
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 24),
                LayoutOrder = 3,

                [Children] = scope:ForPairs(scope:StableKeys(rewards), function(use, scope: typeof(scope), index)
                    return index,
                        scope:RewardSlot({
                            Size = UDim2.fromOffset(120, 120),
                            RewardEntry = scope:KeyOf(rewards, index),
                            BypassesLimit = true,
                            LayoutOrder = index
                        })
                end)
            }),
            scope:Block({
                Size = UDim2.fromScale(1, 0),
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                Wraps = true,
                LayoutOrder = 4,

                [Children] = {
                    scope:PrimaryButton({
                        Text = "Before Cap",
                        Size = UDim2.fromOffset(160, 40),
                        LayoutOrder = 1,
                        [OnEvent("Activated")] = function()
                            setProgress(1)
                        end
                    }),
                    scope:PrimaryButton({
                        Text = "At Cap",
                        Size = UDim2.fromOffset(160, 40),
                        LayoutOrder = 2,
                        [OnEvent("Activated")] = function()
                            setProgress(2)
                        end
                    }),
                    scope:PrimaryButton({
                        Text = "After Reset",
                        Size = UDim2.fromOffset(160, 40),
                        LayoutOrder = 3,
                        [OnEvent("Activated")] = function()
                            timestamp:set(172800)
                        end
                    }),
                    scope:PrimaryButton({
                        Text = "Simulate Drop",
                        Size = UDim2.fromOffset(160, 40),
                        LayoutOrder = 4,
                        [OnEvent("Activated")] = simulateDrop
                    })
                }
            })
        }
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
