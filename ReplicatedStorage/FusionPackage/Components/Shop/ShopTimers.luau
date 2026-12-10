local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(Package.Components.Processors.ShopDirectory.Catalog)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
}

export type Properties = {
    EventStates: Fusion.UsedAs<any>?,
    IsEventShop: Fusion.UsedAs<boolean>?,
    RestockTime: Fusion.UsedAs<number>?,
    Compact: boolean?,
    LayoutOrder: number?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Timers retain the event lifecycle and the shop's server-aligned refresh interval.
    local serverTime = scope:ServerTime()
    local eventText = scope:Computed(function(use)
        local event = use(props.EventStates)
        return if event then use(event.TimerText) else "Schedule Unavailable"
    end)
    local hasEventTimer = scope:Computed(function(use)
        local event = use(props.EventStates)
        return if event then use(event.TimerText) ~= "Permanent" else use(props.IsEventShop)
    end)
    local restockText = scope:Computed(function(use)
        local now = use(serverTime)
        local restockAt = Catalog.RestockAt(use(props.RestockTime), now)
        return restockAt and "Restocks in " .. Utils.formatTime(restockAt - now, 2, "Short")
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local hasEvent = use(hasEventTimer)
        local hasRestock = Catalog.RestockAt(use(props.RestockTime), 0) ~= nil
        if not hasEvent and not hasRestock then
            return
        end

        -- Narrow cards keep both badges on one row without reducing the text size.
        local compact = props.Compact and hasEvent and hasRestock
        local height = if compact then 52 else 34
        local timers = {}
        if hasEvent then
            table.insert(timers, { Name = "EventTimer", Text = eventText })
        end
        if hasRestock then
            table.insert(timers, { Name = "RestockTimer", Text = restockText })
        end

        return scope:Block({
            Name = "ShopTimers",
            Size = UDim2.new(1, 0, 0, height),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),
            LayoutOrder = props.LayoutOrder,

            [Children] = scope:ForPairs(timers, function(use, scope: typeof(scope), index, timer)
                return index,
                    scope:StyledIconLabel({
                        Name = timer.Name,
                        Size = if compact then UDim2.new(0.5, -4, 0, height) else UDim2.fromOffset(0, height),
                        AutomaticSize = if compact then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
                        Theme = "DarkGray",
                        CornerRadius = UDim.new(0, 6),
                        Icon = if compact then nil else Images.Icons_26px.Clock,
                        IconSize = UDim2.fromOffset(20, 20),
                        Padding = UDim.new(0, 6),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8),
                        TextSize = 18,
                        TextXAlignment = if compact then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        Text = scope:Computed(function(use)
                            local text = use(timer.Text) or ""
                            if compact then
                                text = text:gsub("^Restocks in ", "Restock\n")
                                text = text:gsub("^(%a+) in ", "%1 in\n")
                                text = text:gsub("^(%a+) Update ", "%1\nUpdate ")
                                text = text:gsub("^Event Ended$", "Event\nEnded")
                                text = text:gsub("^Schedule Unavailable$", "Schedule\nUnavailable")
                            end
                            return text
                        end),
                        LayoutOrder = index,

                        [Keys.Tooltip] = timer.Text
                    })
            end)
        })
    end)
end
