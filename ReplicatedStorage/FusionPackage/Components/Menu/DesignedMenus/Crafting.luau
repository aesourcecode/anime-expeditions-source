local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local G = UI.Theme.Gradients
local peek = Fusion.peek

export type Data = { Recipes: { Types.Recipe }, Busy: boolean? }
export type Properties = Types.Properties<Data>

local function maximum(recipe)
    local count = math.huge
    for _, requirement in recipe.Requirements do
        if requirement.Amount > 0 then
            count = math.min(count, math.floor(requirement.Owned / requirement.Amount))
        end
    end

    return if count == math.huge then 0 else math.max(0, count)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local category = scope:Value("All")
    local search = scope:Value("")
    local selection = scope:Value(nil)
    local amount = scope:Value(1)
    local onlyCraftable = scope:Value(false)
    local assets = scope:Computed(function(use)
        local result = {}
        for _, recipe in (use(props.Data) or {}).Recipes or {} do
            if
                (use(category) == "All" or use(category) == recipe.Category)
                and (not use(onlyCraftable) or maximum(recipe) > 0)
            then
                result[recipe.Id] = { Asset = recipe.Asset }
            end
        end

        return result
    end)
    local recipe = scope:Computed(function(use)
        for _, entry in (use(props.Data) or {}).Recipes or {} do
            if entry.Id == use(selection) and use(assets)[entry.Id] then
                return entry
            end
        end
    end)
    scope:Observer(assets):onBind(function()
        local current = peek(assets)
        if current[peek(selection)] then
            return
        end
        for _, entry in (peek(props.Data) or {}).Recipes or {} do
            if current[entry.Id] then
                selection:set(entry.Id)
                return
            end
        end
        selection:set(nil)
    end)
    scope:Observer(recipe):onChange(function()
        local entry = peek(recipe)
        amount:set(math.clamp(peek(amount), 1, math.max(1, if entry then maximum(entry) else 1)))
    end)
    return UI.Shell(scope, props, "Crafting", G.BrightYellow, 1300, 720, {
        UI.Panel(scope, "Recipes", 0, 0, 480, 628, {
            UI.Search(scope, search, "Search recipes...", 16, 16, 388),
            UI.Button(scope, "", 416, 16, 48, G.Grey, function()
                onlyCraftable:set(not peek(onlyCraftable))
            end, { Height = 44, Icon = UI.Images.Icons_26px.Filter, Selected = onlyCraftable }),
            UI.Tabs(scope, { "All", "Equipment", "Materials" }, category, 16, 76, 448, G.BrightYellow),
            scope:AssetGrid({
                UIScale = props.DeviceScale,
                Size = UDim2.fromOffset(448, 480),
                Position = UDim2.fromOffset(16, 140),
                Assets = assets,
                InventoryData = assets,
                Selection = selection,
                SearchText = search,
                SlotSize = 128,
                ItemPadding = 16,
                Gradient = G.BrightYellow,
                OnSlotActivated = function(states)
                    selection:set(peek(states.ID))
                end,

                [Fusion.Children] = scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12)
                }
            })
        }),
        scope:Computed(function(use, scope)
            local entry = use(recipe)
            if not entry then
                return UI.Empty(scope, "Select a recipe to see its materials and craft amount.", 500, 0, 768, 450)
            end
            local max = maximum(entry)
            local count = scope:Computed(function(use)
                return math.clamp(use(amount), 1, math.max(1, max))
            end)
            local function change(value)
                amount:set(math.clamp(value, 1, math.max(1, max)))
            end
            local busy = (use(props.Data) or {}).Busy
            local stats = {}
            for _, row in
                entry.Stats or {
                    { "Maximum Crafts", tostring(max) },
                    { "Category", entry.Category }
                }
            do
                table.insert(stats, {
                    row[1],
                    row[2],
                    if string.sub(row[2], 1, 1) == "+" then G.Green.Keypoints[1].Value else row[3]
                })
            end

            return {
                UI.Panel(scope, "RecipeResult", 500, 0, 768, 236, {
                    UI.Slot(scope, { Asset = entry.Asset }, 24, 60, 130),
                    UI.Header(
                        scope,
                        UI.Name(entry.Asset),
                        (UI.Info(entry.Asset).Rarity or "") .. " " .. entry.Category,
                        172,
                        12,
                        584,
                        UI.Gradient(entry.Asset),
                        if max > 0 then "Craftable" else "Missing Items",
                        130,
                        {
                            BadgeColor = if max > 0 then G.Green.Keypoints[1].Value else UI.Theme.Muted,
                            BadgeIcon = if max > 0 then "Check" else "Locked"
                        }
                    ),
                    UI.Stats(scope, stats, 184, 80, 564, 80, props.DeviceScale),
                    UI.Passive(
                        scope,
                        entry.Passive or "Recipe Result",
                        entry.PassiveDescription or UI.Info(entry.Asset).Description or "",
                        184,
                        172,
                        564,
                        48,
                        props.DeviceScale
                    )
                }),
                UI.Panel(scope, "Requirements", 500, 252, 768, 210, {
                    UI.Panel(scope, "RequiredItems", 16, 16, 736, 178, {
                        UI.Text(scope, "Required Items", 12, 0, 520, 42, "Label", { Color = UI.Theme.Muted }),
                        UI.Badge(
                            scope,
                            scope:Computed(function(use)
                                return `{use(count)} Craft(s)`
                            end),
                            574,
                            8,
                            150
                        ),
                        UI.Line(scope, 12, 42, 712),
                        UI.Requirements(scope, entry.Requirements, count, 120, 50, 496, props.DeviceScale)
                    }, { Black = true })
                }),
                UI.Panel(scope, "CraftAmount", 500, 482, 768, 64, {
                    UI.Text(scope, "Craft Amount", 16, 0, 160, 64, "Label"),
                    UI.Button(scope, "−", 182, 10, 44, G.Grey, function()
                        change(peek(count) - 1)
                    end, {
                        Height = 44,
                        Disabled = scope:Computed(function(use)
                            return use(count) <= 1
                        end)
                    }),
                    UI.Badge(
                        scope,
                        scope:Computed(function(use)
                            return tostring(use(count))
                        end),
                        238,
                        16,
                        68,
                        nil,
                        32
                    ),
                    UI.Button(scope, "+", 318, 10, 44, G.Grey, function()
                        change(peek(count) + 1)
                    end, {
                        Height = 44,
                        Disabled = scope:Computed(function(use)
                            return use(count) >= max
                        end)
                    }),
                    UI.QuantitySlider(scope, {
                        Size = UDim2.fromOffset(210, 24),
                        Position = UDim2.fromOffset(390, 20),
                        Value = amount,
                        Min = 1,
                        Max = math.max(1, max),
                        Step = 1,
                        Gradient = G.BrightYellow,
                        Disabled = max <= 1,
                        OnChange = change
                    }),
                    UI.Button(scope, "Max", 628, 10, 124, G.Grey, function()
                        change(max)
                    end, { Height = 44, Disabled = max == 0 })
                }),
                UI.ActionButton(
                    scope,
                    props,
                    scope:Computed(function(use)
                        return if busy then "Crafting..." else `Craft {use(count)}× {UI.Name(entry.Asset)}`
                    end),
                    500,
                    566,
                    520,
                    G.Green,
                    function()
                        UI.Emit(props, "Craft", { Id = entry.Id, Asset = entry.Asset, Amount = peek(count) })
                    end,
                    { Disabled = max == 0 or busy or props.OnAction == nil }
                ),
                UI.ActionButton(scope, props, "Quick Craft", 1036, 566, 232, G.Grey, function()
                    UI.Emit(props, "QuickCraft", { Id = entry.Id, Asset = entry.Asset })
                end, { Disabled = busy or props.OnAction == nil })
            }
        end)
    })
end
