local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

const AUGMENT_LABEL_GRADIENT = Utils.overlay(Colors.Gradients.PortalAugment)

local RewardProcessor = require(Package.Components.Processors.Reward)
local Slot = require(Package.Components.Base.Slot)
local Components = {
    Slot = Slot,
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    GradientShine = require(Package.Components.Effects.GradientShine),
    RewardProcessor = require(Package.Components.Processors.Reward),
    InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit)
}

export type Properties = Slot.Properties & {
    RewardEntry: Fusion.UsedAs<Types.RewardEntry>,
    RewardStates: RewardProcessor.State?,
    HideChance: Fusion.UsedAs<boolean>?,
    HidePity: Fusion.UsedAs<boolean>?,
    EnemyDropGroupSize: Fusion.UsedAs<number?>?,
    EnemyDropGroupExpanded: Fusion.UsedAs<boolean?>?,
    BypassesLimit: Fusion.UsedAs<boolean>?,
    PityData: Fusion.UsedAs<{}>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local rewardStates: RewardProcessor.State = props.RewardStates or scope:RewardProcessor(props.RewardEntry)
    local isEnemyDropGroup = scope:IsValid(props.EnemyDropGroupSize)
    local dailyCapDisplay = scope:KeyOf(rewardStates.Entry, "DailyCapDisplay")
    local pity = scope:KeyOf(rewardStates.Entry, "Pity")
    local oneTimePity = scope:KeyOf(rewardStates.Entry, "OneTimePity")
    local hasPity = scope:IsValid(pity)

    local mvpBuff = scope:KeyOf(rewardStates.Entry, "MVPBuff")
    local portalAugment = scope:KeyOf(rewardStates.Entry, "RewardAugment")
    local hostRestriction = scope:KeyOf(rewardStates.Entry, "Host")
    local hasMVPBuff = scope:IsValid(mvpBuff)
    local hasAugment = scope:IsValid(portalAugment)
    local hasHostRestriction = scope:IsValid(hostRestriction)
    local isClaimed = scope:TKeyOf(rewardStates.Entry, { "Claimed" }, props.Claimed)

    local isLimitReached = scope:Or(
        rewardStates.LimitReached,
        scope:Flatten(scope:Computed(function(use, scope: typeof(scope))
            local inventoryLimitStates = scope:InventoryLimitProcessor(rewardStates.Type)
            return inventoryLimitStates.LimitReached
        end))
    )
    local displayLimitReached = scope:Computed(function(use, scope: typeof(scope))
        return not use(props.BypassesLimit) and not use(props.HideChance) and use(isLimitReached)
    end)

    return scope:Slot(Utils.merge(props, {
        AssetStates = rewardStates,
        PreviewRange = scope:Computed(function(use)
            local data = use(rewardStates.Data) or {}
            local assetStats = data.Stats or {}
            return next(assetStats) == nil
        end),
        Selling = rewardStates.Sold,
        Claimed = isClaimed,
        Disabled = scope:Or(props.Disabled, displayLimitReached),
        Header = scope:Computed(function(use, scope: typeof(scope))
            if use(isEnemyDropGroup) then
                return if use(props.EnemyDropGroupExpanded) then "−" else "+"
            end

            local amount = use(rewardStates.Amount)
            local amountType = type(amount)

            if amountType == "number" then
                if amount >= 1_000_000 then
                    return `{Utils.convertNumber(amount)}x`
                end
                return `{Utils.formatNumber(amount)}x`
            elseif amountType == "table" then
                local min, max = amount[1], amount[2]
                return `{min}-{max}x`
            end
            if amount then
                return amount
            end
        end),
        HeaderGradient = scope:Switch(rewardStates.FirstTimeReward)({
            Default = Colors.Gradients.White,
            [true] = Colors.Gradients.Yen
        }),
        Label = scope:Computed(function(use, scope: typeof(scope))
            if use(props.HideChance) or use(isEnemyDropGroup) then
                return
            end

            local chance = use(rewardStates.Chance) or 100
            if chance >= 100 then
                return
            end

            local maxChance = use(rewardStates.MaxChance)
            local formattedChance = `{Utils.roundNumber(chance, 2)}%`

            if maxChance then
                formattedChance ..= ` - {Utils.roundNumber(maxChance, 2)}%`
            end
            return formattedChance
        end),
        LabelGradient = scope:Switch(hasAugment)({
            Default = Colors.Gradients.BrightYellow,
            [true] = AUGMENT_LABEL_GRADIENT
        }),
        TextContent = {
            DailyCap = scope:Computed(function(use, scope: typeof(scope))
                if not use(dailyCapDisplay) then
                    return
                end

                return scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = scope:Computed(function(use)
                        local cap = use(dailyCapDisplay)
                        return `Daily {cap.Progress}/{cap.Limit}`
                    end),
                    TextSize = 14,
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextGradient = scope:Computed(function(use)
                        local cap = use(dailyCapDisplay)
                        return if cap.Replacement then Colors.Gradients.LightGrey else Colors.Gradients.BrightGreen
                    end),
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                    RichText = false,
                    LayoutOrder = -25
                })
            end),
            Pity = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HidePity) or not use(hasPity) then
                    return
                end

                local pityData = props.PityData and scope:TKeyOf(props.PityData, { rewardStates.Asset })
                    or scope:TKeyOf(Dependencies.PlayerData, {
                        "CompletedMaps",
                        scope:TKeyOf(rewardStates.Entry, { "Gamemode" }, "Any"),
                        scope:TKeyOf(rewardStates.Entry, { "MapName" }, "Any"),
                        scope:TKeyOf(rewardStates.Entry, { "ActName" }, "Any"),
                        scope:TKeyOf(rewardStates.Entry, { "Difficulty" }, "Any"),
                        "PityData",
                        rewardStates.Asset
                    })
                local pityProgress = scope:TKeyOf(pityData, "Pity")
                local isClaimed = scope:TKeyOf(pityData, "Claimed")

                return scope:Computed(function(use, scope: typeof(scope))
                    if use(oneTimePity) and use(isClaimed) then
                        return
                    end

                    return scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use)
                            local pityProgress = use(pityProgress)
                            local pity = use(pity) or 0

                            if pityProgress then
                                return `{Utils.roundNumber(pityProgress, 1)}/{pity} Pity`
                            end
                            return `{pity} Pity`
                        end),
                        TextSize = 16,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        TextYAlignment = Enum.TextYAlignment.Bottom,
                        TextGradient = Colors.Gradients.BrightYellow,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        RichText = false,
                        LayoutOrder = -50
                    })
                end)
            end)
        },
        Icons = {
            [9] = scope:Computed(function(use, scope: typeof(scope))
                local cap = use(dailyCapDisplay)
                if not cap then
                    return
                end

                local assetName = Dependencies.Information:GetAssetDisplayName(cap.Asset)
                local description = `{assetName}: {cap.Progress}/{cap.Limit} drops obtained today.`
                if cap.Replacement then
                    local replacementName = Dependencies.Information:GetAssetDisplayName(cap.Replacement)
                    description ..= ` Daily cap reached; this entry now awards {replacementName} at the same chance.`
                end
                description ..= " Resets daily at 00:00 UTC."

                return {
                    Icon = Images.Icons_26px.Warning,
                    Gradient = if cap.Replacement then Colors.Gradients.LightGrey else Colors.Gradients.BrightGreen,
                    Tooltip = description
                }
            end),
            [1] = scope:Computed(function(use, scope: typeof(scope))
                if use(displayLimitReached) then
                    return {
                        Icon = Images.Icons_26px.Warning,
                        Gradient = Colors.Gradients.BrightRed,
                        Tooltip = function(scope: Fusion.Scope)
                            local scope = innerScope(scope, Fusion, State, Components)

                            return scope:BaseTooltip({
                                Title = "Inventory Limit",
                                Subtitle = "Game Warning",
                                SubtitleGradient = Colors.Gradients.BrightRed,
                                SubtitleGradientRotation = 90,
                                Description = "You've reached the max inventory limit! You will not receive this reward, even if it drops!",
                                Gradient = Colors.Gradients.BrightRed
                            })
                        end
                    }
                end
            end),
            [2] = scope:Computed(function(use, scope: typeof(scope))
                if use(rewardStates.FirstTimeReward) then
                    return {
                        Icon = Images.Icons_26px.Gift,
                        Gradient = Colors.Gradients.Yen,
                        Tooltip = "First Clear Boost"
                    }
                end
            end),
            [3] = scope:Computed(function(use, scope: typeof(scope))
                if use(isEnemyDropGroup) then
                    return {
                        Icon = Images.Icons_26px.Skull,
                        Gradient = Colors.Gradients.White,
                        Tooltip = scope:Computed(function(use)
                            local action = if use(props.EnemyDropGroupExpanded) then "hide" else "view"
                            return `Multiple enemies in this stage drop this item. Click the slot to {action} individual enemy drops and their chances.`
                        end)
                    }
                end
                if use(rewardStates.IsEnemyDrop) then
                    local enemyName =
                        scope:KeyOf(Dependencies.Information.Enemies.List, rewardStates.EnemyName, "DisplayName")
                    return {
                        Icon = Images.Icons_26px.Skull,
                        Gradient = Colors.Gradients.White,
                        Tooltip = scope:Output(
                            string.format,
                            `Drops from {Utils.weight("%s", "ExtraBold")}`,
                            enemyName
                        )
                    }
                end
            end),
            [4] = scope:Computed(function(use, scope: typeof(scope))
                if use(rewardStates.IsWaveDrop) then
                    return {
                        Icon = Images.Icons_26px.Compass,
                        Gradient = Colors.Gradients.Blue,
                        Tooltip = scope:Computed(function(use, scope: typeof(scope))
                            local waveInterval = use(rewardStates.WaveInterval)
                            local waveStart = use(rewardStates.WaveStart)
                            local waveCap = use(rewardStates.WaveCap)
                            local output = `Drops every {Utils.weight(waveInterval, "ExtraBold")} waves`

                            if waveStart then
                                output ..= `, from wave {Utils.weight(waveStart, "ExtraBold")}`
                            end
                            if waveCap then
                                output ..= ` until wave {waveCap}`
                            end
                            return output
                        end)
                    }
                end
            end),
            [5] = scope:Computed(function(use, scope: typeof(scope))
                if use(rewardStates.Buffed) then
                    return {
                        Icon = Images.Icons_26px.Upgrade,
                        Gradient = Colors.Gradients.Yen,

                        Tooltip = "Stage Buffed"
                    }
                end
            end),
            [6] = scope:Computed(function(use, scope: typeof(scope))
                if use(hasMVPBuff) then
                    return {
                        Icon = Images.Icons_26px.Crown,
                        Gradient = Colors.Gradients.Yen,
                        Tooltip = scope:Output(string.format, "MVP Boost: +%i%%", mvpBuff)
                    }
                end
            end),
            [7] = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasAugment) then
                    return
                end

                return {
                    Icon = Images.Icons_26px.PortalAugmentStar,
                    Gradient = AUGMENT_LABEL_GRADIENT,
                    Tooltip = scope:Computed(function(use)
                        local portalAugment = use(portalAugment) or 0
                        local boost = Dependencies.Information.Portals.AugmentChanceBoosts[portalAugment] or 0
                        local output = `+{boost}% Chance`

                        if use(hasPity) then
                            output ..= " & Pity Progress"
                        end
                        return output
                    end)
                }
            end),
            [8] = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasHostRestriction) then
                    return
                end

                return {
                    Icon = scope:Switch(hostRestriction)({
                        Default = Images.Icons_26px.SlashedCrown,
                        [true] = Images.Icons_26px.Crown
                    }),
                    Gradient = scope:Switch(hostRestriction)({
                        Default = Colors.Gradients.LightGrey,
                        [true] = Colors.Gradients.Yen
                    }),
                    Tooltip = scope:Switch(hostRestriction)({
                        Default = "Non-Host Only",
                        [true] = "Host Only"
                    })
                }
            end)
        },

        InnerChildren = {
            InventoryLimit = scope:Computed(function(use, scope: typeof(scope))
                if not use(displayLimitReached) then
                    return
                end

                return scope:Stroke({
                    Thickness = 2,
                    Color = Colors.White,
                    CornerRadius = Constants.CornerRadius.Slot,

                    [Children] = scope:New "UIGradient" {
                        Color = Colors.Gradients.BrightRed,
                        Rotation = 90
                    }
                })
            end),
            Augment = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasAugment) then
                    return
                end

                return {
                    scope:Stroke({
                        Thickness = 2,
                        Color = Colors.White,
                        CornerRadius = Constants.CornerRadius.Slot,

                        [Children] = scope:New "UIGradient" {
                            Color = Colors.Gradients.PortalAugment,
                            Rotation = 90
                        }
                    }),
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0.25,
                        ZIndex = 4,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = Constants.CornerRadius.Slot
                            },
                            scope:GradientShine({
                                Color = AUGMENT_LABEL_GRADIENT,
                                Speed = 0.25,
                                Interval = 0.5,
                                Rotation = -90
                            })
                        }
                    }
                }
            end)
        }
    }))
end
