local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyleThemes = Package.Components.Base.StyledBlock.Themed
local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    PlayerProcessor = require(Package.Components.Processors.Player),
    EventInfoProcessor = require(Package.Components.Processors.Event.EventInfo)
}

export type Properties = {
    EventId: Fusion.UsedAs<string>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local osTime = scope:ServerTime()
    local playerEventData = scope:KeyOf(Dependencies.PlayerData, "EventData", props.EventId)
    local eventInfo = scope:EventInfoProcessor(props.EventId)

    local gradient = scope:Fallback(scope:KeyOf(eventInfo, "Gradient"), Colors.Gradients.BrightYellow)

    -- Map
    local mapStates = scope:MapProcessor({
        MapName = scope:KeyOf(eventInfo, "MapName"),
        Gamemode = scope:KeyOf(eventInfo, "Gamemode")
    })

    -- Descriptions
    local descriptions = scope:KeyOf(eventInfo, "Descriptions")
    local descriptionCount = scope:Length(descriptions)
    local hasDescriptions = scope:IsFilled(descriptions)
    local descriptionKeys = scope:Computed(function(use, scope: typeof(scope))
        local descriptionCount = use(descriptionCount) or 0
        return table.create(descriptionCount, true)
    end)

    -- Schedule
    local currentUpdate = Dependencies.Information.Update
    local currentSchedule = scope:Computed(function(use, scope: typeof(scope))
        local eventInfo = use(eventInfo) or {}
        if eventInfo.GetCurrentSchedule then
            local currentUpdate = use(currentUpdate)
            local osTime = use(osTime)
            return eventInfo:GetCurrentSchedule(osTime, currentUpdate)
        end
    end)

    local startUpdate = scope:KeyOf(currentSchedule, "StartUpdate")
    local endUpdate = scope:KeyOf(currentSchedule, "EndUpdate")
    local isTimedEvent = scope:Or(scope:IsValid(startUpdate), scope:IsValid(endUpdate))
    local isPermanent = scope:KeyOf(eventInfo, "Permanent")

    local hasUpdateStarted = scope:Computed(function(use, scope: typeof(scope))
        local currentUpdate = use(currentUpdate) or 0
        local startUpdate = use(startUpdate) or 0
        return currentUpdate >= startUpdate
    end)
    local hasUpdateEnded = scope:Computed(function(use, scope: typeof(scope))
        local isPermanent = use(isPermanent)
        if isPermanent then
            return false
        end

        local currentUpdate = use(currentUpdate) or 0
        local endUpdate = use(endUpdate)
        return endUpdate ~= nil and currentUpdate >= endUpdate
    end)

    -- Time
    local startTime = scope:KeyOf(currentSchedule, "StartTime")
    local endTime = scope:KeyOf(currentSchedule, "EndTime")

    local timeUntilStart = scope:Computed(function(use, scope: typeof(scope))
        local startTime = use(startTime) or 0
        local osTime = use(osTime) or 0
        return math.max(startTime - osTime, 0)
    end)
    local hasTimeStarted = scope:IsEqual(timeUntilStart, 0)
    local hasEventStarted = scope:Switch(isTimedEvent)({
        [false] = hasTimeStarted,
        [true] = hasUpdateStarted
    })

    local timeUntilEnd = scope:Computed(function(use, scope: typeof(scope))
        local endTime = use(endTime) or 0
        local osTime = use(osTime) or 0
        return math.max(endTime - osTime, 0)
    end)
    local hasTimeEnded = scope:And(scope:IsEqual(timeUntilEnd, 0), scope:Not(isPermanent))
    local hasEventEnded = scope:Switch(isTimedEvent)({
        [false] = hasTimeEnded,
        [true] = hasUpdateEnded
    })
    local isActive = scope:Computed(function(use, scope: typeof(scope))
        local eventInfo = use(eventInfo) or {}
        if eventInfo.IsActive then
            local currentUpdate = use(currentUpdate)
            local osTime = use(osTime)
            return eventInfo:IsActive(osTime, currentUpdate)
        end
    end)
    local isInactive = scope:Not(isActive, isPermanent)

    local timerText = scope:Computed(function(use, scope: typeof(scope))
        local hasStarted = use(hasEventStarted)
        local hasEnded = use(hasEventEnded)
        local isTimedEvent = use(isTimedEvent)

        if not hasStarted then
            if isTimedEvent then
                local startUpdate = use(startUpdate)
                return `Starts Update {startUpdate}`
            end
            local timeLeft = use(timeUntilStart) or 0
            return "Starts in " .. Utils.formatTime(timeLeft, 2, "Short")
        elseif not hasEnded then
            local isPermanent = use(isPermanent)
            if isPermanent then
                return "Permanent"
            end

            if isTimedEvent then
                local endUpdate = use(endUpdate)
                return `Ends Update {endUpdate}`
            end
            local timeLeft = use(timeUntilEnd) or 0
            return "Ends in " .. Utils.formatTime(timeLeft, 2, "Short")
        end
        return "Event Ended"
    end)

    -- Stages
    local queueData = scope:KeyOf(eventInfo, "QueueData")
    local actName = scope:KeyOf(queueData, "ActName")
    local hasStages = scope:IsValid(queueData)
    local isActLocked = scope:IsValid(actName)

    -- Footer
    local actions = scope:Fallback(scope:KeyOf(eventInfo, "Actions"), {})
    local shopKey = scope:KeyOf(eventInfo, "ShopKey")
    local menuKey = scope:KeyOf(eventInfo, "Menu")
    local bannerKey = scope:KeyOf(eventInfo, "Banner")
    local questCategories = scope:KeyOf(eventInfo, "QuestCategories")
    local hasShop = scope:IsValid(shopKey)
    local hasMenu = scope:IsValid(menuKey)
    local hasBanner = scope:IsValid(bannerKey)
    local hasQuests = scope:And(scope:Not(scope:KeyOf(eventInfo, "HideQuests")), scope:IsFilled(questCategories))
    local hasActions = scope:IsFilled(actions)
    local hasFooter = scope:Or(hasStages, hasShop, hasMenu, hasQuests, hasBanner, hasActions)

    -- Model
    local unit = scope:KeyOf(eventInfo, "Unit")
    local skin = scope:KeyOf(eventInfo, "Skin")
    local username = scope:KeyOf(eventInfo, "Username")
    local featuredAsset = scope:KeyOf(eventInfo, "FeaturedAsset")
    local userId = scope:KeyOf(eventInfo, "UserId")
    local unitStates = scope:UnitProcessor({
        Asset = unit,
        Skin = skin,
        Data = featuredAsset
    })
    local playerStates = scope:PlayerProcessor({
        Username = username,
        UserId = userId
    })
    local model = scope:Fallback(unitStates.Model, playerStates.Model)
    local hasModel = scope:IsValid(model)

    -- Progress
    local progressDisplay = scope:KeyOf(eventInfo, "ProgressDisplay")
    local hasProgressDisplay = scope:IsValid(progressDisplay)

    local maxProgress = scope:Computed(function(use, scope: typeof(scope))
        local eventInfo = use(eventInfo) or {}
        if eventInfo.GetMaxProgress then
            local playerData = use(Dependencies.PlayerData)
            return eventInfo:GetMaxProgress(playerData)
        end
        return 1
    end)
    local progress = scope:Computed(function(use, scope: typeof(scope))
        local eventInfo = use(eventInfo) or {}
        if eventInfo.GetProgress then
            local playerData = use(Dependencies.PlayerData)
            return eventInfo:GetProgress(playerData)
        end
        return 0
    end)
    local remainingProgress = scope:Computed(function(use, scope: typeof(scope))
        local eventInfo = use(eventInfo) or {}
        if eventInfo.GetRemainingProgress then
            local playerData = use(Dependencies.PlayerData)
            return eventInfo:GetRemainingProgress(playerData)
        end
        return 1
    end)
    local progressPercentage = scope:Computed(function(use, scope: typeof(scope))
        local maxProgress = use(maxProgress) or 1
        local progress = use(progress) or 0
        return math.clamp(progress / math.max(maxProgress, 1), 0, 1)
    end)
    local remainingPercentage = scope:Computed(function(use, scope: typeof(scope))
        local maxProgress = use(maxProgress) or 1
        local remainingProgress = use(remainingProgress) or 1
        return math.clamp(remainingProgress / math.max(maxProgress, 1), 0, 1)
    end)

    local hasNotification = scope:Computed(function(use, scope: typeof(scope))
        if use(isInactive) then
            return
        end

        local eventInfo = use(eventInfo) or {}
        if eventInfo.HasNotification then
            local playerData = use(Dependencies.PlayerData)
            return eventInfo:HasNotification(playerData)
        end
        return false
    end)

    -- Rewards
    local previewRewards = scope:Computed(function(use, scope: typeof(scope))
        local eventInfo = use(eventInfo) or {}
        if eventInfo.GetRewardPreview then
            local playerData = use(Dependencies.PlayerData)
            return eventInfo:GetRewardPreview(playerData) or {}
        end
        return {}
    end)
    local hasRewardPreview = scope:IsFilled(previewRewards)

    -- SubFooter
    local effects = scope:KeyOf(eventInfo, "Effects")
    local effectCount = scope:Length(effects)
    local hasEffects = scope:IsFilled(effects)
    local effectKeys = scope:Computed(function(use, scope: typeof(scope))
        local effectCount = use(effectCount) or 0
        return table.create(effectCount, true)
    end)
    local hasSubFooter = scope:Or(hasProgressDisplay)

    local frameName = scope:Fallback(scope:KeyOf(eventInfo, "Frame"), "Default")
    local styledFrame = scope:Computed(function(use, scope: typeof(scope))
        local frameName = use(frameName) or "Default"
        local moduleScript = StyleThemes:FindFirstChild(frameName) or StyleThemes:FindFirstChild("Default")
        local success, result = pcall(require, moduleScript)

        if success then
            return result
        else
            warn(`Unable to load Event Frame {frameName}!`)
            warn(result)
        end
    end)

    return {
        Info = eventInfo,
        PlayerData = playerEventData,

        EventId = props.EventId,
        DisplayName = scope:KeyOf(eventInfo, "DisplayName"),
        Icon = scope:TKeyOf(eventInfo, { "Icon" }, "rbxassetid://113074231869741"),
        Map = mapStates,
        Unit = unitStates,
        Player = playerStates,
        FeaturedAsset = featuredAsset,
        Model = model,
        ModelRotation = scope:KeyOf(eventInfo, "ModelRotation"),
        HasModel = hasModel,

        StartTime = startTime,
        StartUpdate = startUpdate,
        EndTime = endTime,
        EndUpdate = endUpdate,
        TimeUntilStart = timeUntilStart,
        TimeUntilEnd = timeUntilEnd,
        HasStarted = hasEventStarted,
        HasEnded = hasEventEnded,
        IsActive = isActive,
        IsInactive = isInactive,
        IsTimedEvent = isTimedEvent,
        IsPermanent = isPermanent,
        TimerText = timerText,

        QueueData = queueData,
        HasStages = hasStages,
        IsActLocked = isActLocked,
        RewardPreview = previewRewards,
        HasRewardPreview = hasRewardPreview,

        Progress = progress,
        MaxProgress = maxProgress,
        RemainingProgress = remainingProgress,
        ProgressPercentage = progressPercentage,
        RemainingPercentage = remainingPercentage,
        ProgressDisplay = progressDisplay,
        RemainingText = scope:Fallback(scope:KeyOf(eventInfo, "RemainingText"), "Remaining Count:"),
        ProgressText = scope:Fallback(scope:KeyOf(eventInfo, "ProgressText"), "Event Progress:"),
        HasNotification = hasNotification,

        Label = scope:Fallback(scope:KeyOf(eventInfo, "Label"), "Limited Event"),
        BackgroundImage = scope:Fallback(scope:KeyOf(eventInfo, "BackgroundImage"), mapStates.PreviewImage),
        Gradient = gradient,
        ActiveGradient = scope:Switch(isInactive)({
            [true] = Colors.Gradients.Grey,
            [false] = gradient
        }),
        Frame = frameName,
        StyledFrame = styledFrame,
        Layout = scope:Fallback(scope:KeyOf(eventInfo, "Layout"), "Default"),
        Content = scope:Fallback(scope:KeyOf(eventInfo, "Content"), "Default"),
        Background = scope:Fallback(scope:KeyOf(eventInfo, "Background"), "Default"),
        LayoutOrder = scope:Fallback(scope:KeyOf(eventInfo, "LayoutOrder"), 100),
        HideFromMenu = scope:KeyOf(eventInfo, "HideFromMenu"),

        Descriptions = descriptions,
        DescriptionCount = descriptionCount,
        DescriptionKeys = descriptionKeys,
        HasDescriptions = hasDescriptions,
        Effects = effects,
        EffectCount = effectCount,
        EffectKeys = effectKeys,
        HasEffects = hasEffects,

        Actions = actions,
        ShopKey = shopKey,
        MenuKey = menuKey,
        BannerKey = bannerKey,
        QuestCategories = questCategories,
        HasShop = hasShop,
        HasMenu = hasMenu,
        HasBanner = hasBanner,
        HasQuests = hasQuests,
        HasActions = hasActions,
        HasFooter = hasFooter,
        HasSubFooter = hasSubFooter
    }
end

export type State = typeof(processor())
return processor
