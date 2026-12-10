local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ItemProcessor = require(Package.Components.Processors.Asset.Item)
local PromptWindow = require(Package.Components.Base.Prompt.Window)
local RewardProcessor = require(Package.Components.Processors.Reward)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    RewardGrid = require(Package.Components.Base.VirtualGrid.Rewards),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer)
}

type Properties = PromptWindow.Properties & {
    BannerName: Fusion.UsedAs<string>,
    ItemStates: ItemProcessor.State?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Rates: Fusion.UsedAs<Types.BannerRates?>,
    Settings: Fusion.UsedAs<{}>,
    OnChange: (rarity: string, isShiny: boolean, newValue: boolean) -> nil,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(800, 0),
    Padding = UDim.new(0, 12),
    HideCloseButton = true,
    NextStackOrder = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    -- States
    local itemStates = props.ItemStates
    local autoSellData = scope:TKeyOf(Dependencies.PlayerData, { "Settings", "LootboxAutoSell", itemStates.Asset }, {})
    local rewards = scope:TKeyOf(itemStates.Info, "Rewards", {})

    local sellableRewards = scope:Computed(function(use)
        local rewards = use(rewards)
        local output = {}

        for _, rewardEntry in rewards do
            local assetType = Dependencies.Information:GetAssetType(rewardEntry.Asset)
            local typeInfo = Dependencies.Information.AssetTypes[assetType] or {}
            local sellValues = typeInfo.SellValues
            if not sellValues then
                continue
            end

            table.insert(output, rewardEntry)

            if assetType == "Unit" then
                local modifiedEntry = table.clone(rewardEntry)
                local assetData = table.clone(modifiedEntry.Data or {})
                modifiedEntry.Data = assetData
                modifiedEntry.Chance = nil
                modifiedEntry.Pity = nil
                assetData.Shiny = true
                table.insert(output, modifiedEntry)
            end
        end
        return output
    end)
    local displayedRewards = scope:Computed(function(use)
        local sellableRewards = use(sellableRewards)
        local autoSellData = use(autoSellData)
        local output = {}

        for index, rewardEntry in sellableRewards do
            local isShiny = rewardEntry.Data and rewardEntry.Data.Shiny
            local settingsKey = if isShiny then `{rewardEntry.Asset}_Shiny` else rewardEntry.Asset
            local isAutoSold = autoSellData[settingsKey]
            if isAutoSold then
                local modifiedEntry = table.clone(rewardEntry)
                modifiedEntry.Sold = true
                output[index] = modifiedEntry
            else
                output[index] = rewardEntry
            end
        end
        return output
    end)

    -- Styling
    local gradient = itemStates.AssetGradient

    -- Functions
    local function toggleAutoSell(assetName: number, isShiny: boolean?)
        local autoSellData = peek(autoSellData)
        local lootboxName = peek(itemStates.Asset)
        local settingsKey = if isShiny then `{assetName}_Shiny` else assetName
        local newValue = not autoSellData[settingsKey]
        Actions.FireNode(
            "CHANGE_LOOTBOX_AUTOSELL_SETTING",
            "FireServer",
            peek(lootboxName),
            assetName,
            isShiny,
            newValue
        )
    end

    scope:PromptWindow(Utils.merge(props, {
        [Children] = {
            Header = scope:PromptHeader({
                Text = "Auto Sell Settings",

                [Children] = {
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = itemStates.DisplayName,
                        TextSize = 20,
                        TextGradient = gradient,
                        GradientRotation = 90,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 10
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Click a reward to toggle auto-selling!",
                        TextWrapped = true,
                        TextSize = 22,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    }),
                    scope:DarkGrayVirtualGrid({
                        Size = UDim2.new(1, 0, 0, 320),
                        BackgroundTransparency = 1,
                        Rewards = displayedRewards,
                        SlotSize = 100,
                        ItemHeight = 100,
                        ItemPadding = 8,
                        DisableSelection = true,
                        BypassesLimit = true,
                        ScrollingFrameConstructor = Components.RewardGrid,

                        OnSlotActivated = function(slotIndex: number, rewardStates: RewardProcessor.State)
                            toggleAutoSell(peek(rewardStates.Asset), peek(rewardStates.Shiny))
                        end
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = scope:PrimaryButton({
                    Size = UDim2.fromOffset(200, 56),
                    Text = "Close",
                    Color = Colors.Gray,
                    TextSize = 22,
                    LayoutOrder = 3,

                    [OnEvent("Activated")] = function()
                        promptScope:doCleanup()
                    end
                })
            })
        }
    }))
    return promptScope
end
