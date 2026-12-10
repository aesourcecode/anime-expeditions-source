local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local Theme = UI.Theme
local G = Theme.Gradients
local peek = Fusion.peek

export type Data = { Entries: { Types.InventoryEntry }, Capacity: number }
export type Properties = Types.Properties<Data>

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local category = scope:Value("Equipment")
    local selection = scope:Value(nil)
    local search = scope:Value("")
    local sorter = scope:Value("Rarity")
    local selectedIDs = scope:Value(nil)
    local entries = scope:Computed(function(use)
        local output = {}
        for _, entry in (use(props.Data) or {}).Entries or {} do
            if entry.Category == use(category) then
                local value = table.clone(entry.Data or {})
                value.Asset = entry.Asset
                value.Amount = entry.Amount or 1
                output[entry.Id] = value
            end
        end

        return output
    end)
    local selected = scope:Computed(function(use)
        for _, entry in (use(props.Data) or {}).Entries or {} do
            if entry.Id == use(selection) and entry.Category == use(category) then
                return entry
            end
        end
    end)
    scope:Observer(entries):onBind(function()
        local current = peek(entries)
        if current[peek(selection)] then
            return
        end
        for _, entry in (peek(props.Data) or {}).Entries or {} do
            if current[entry.Id] then
                selection:set(entry.Id)
                return
            end
        end
        selection:set(nil)
    end)
    return UI.Shell(scope, props, "Items", G.Blue, 1300, 720, {
        UI.Navigation(
            scope,
            { "Items", "Portals", "Equipment", "Skins", "Accessories", "Mounts" },
            category,
            0,
            0,
            224,
            628,
            G.Blue,
            props.DeviceScale
        ),
        scope:Computed(function(use, scope)
            local count = 0
            for _ in use(entries) do
                count += 1
            end

            return UI.Header(
                scope,
                use(category),
                nil,
                244,
                0,
                636,
                G.Blue,
                `Sorted by {if use(sorter) == "DisplayName" then "Name" else "Rarity"}`,
                196,
                {
                    TitleWidth = 126,

                    Content = UI.Badge(scope, `{count} Items`, 150, 8, 112, Theme.Muted)
                }
            )
        end),
        UI.Panel(scope, "Inventory", 244, 54, 636, 498, {
            scope:AssetGrid({
                UIScale = props.DeviceScale,
                Size = UDim2.fromOffset(604, 466),
                Position = UDim2.fromOffset(16, 16),
                Assets = entries,
                InventoryData = entries,
                Selection = selection,
                SelectedIDs = selectedIDs,
                SearchText = search,
                Sorter = sorter,
                SlotSize = 130,
                ItemPadding = 16,
                Gradient = G.Blue,
                DisplayType = "Inventory",
                OnSlotActivated = function(states)
                    local id = peek(states.ID)
                    selection:set(id)
                    if peek(selectedIDs) then
                        local value = table.clone(peek(selectedIDs))
                        value[id] = if value[id] then nil else true
                        selectedIDs:set(value)
                    end
                end,

                [Fusion.Children] = scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12)
                }
            })
        }),
        scope:Computed(function(use, scope)
            local data = use(props.Data) or { Entries = {}, Capacity = 0 }

            return UI.Panel(scope, "Capacity", 244, 568, 636, 60, {
                UI.Text(scope, "Inventory Capacity", 16, 4, 192, 24, "Meta", { Color = Theme.Muted }),
                UI.Text(scope, `{#data.Entries} / {data.Capacity}`, 208, 4, 84, 24, "Meta", {
                    Align = Enum.TextXAlignment.Right
                }),
                UI.Track(scope, 16, 35, 276, #data.Entries, data.Capacity, G.Blue),
                UI.Button(scope, if use(selectedIDs) then "Done" else "Select", 428, 8, 196, G.Grey, function()
                    selectedIDs:set(if peek(selectedIDs) then nil else {})
                end, { Height = 44, Selected = use(selectedIDs) ~= nil })
            }, { Black = true })
        end),
        scope:Computed(function(use, scope)
            local entry = use(selected)
            if not entry then
                return UI.Empty(scope, "Select an item to inspect it.", 900, 0, 368, 538)
            end
            local info = UI.Info(entry.Asset)
            local gradient = UI.Gradient(entry.Asset)
            local stats = {}
            for _, row in
                entry.Stats or {
                    { "Rarity", info.Rarity or "—" },
                    { "Type", entry.Category },
                    { "Owned", tostring(entry.Amount or 1) }
                }
            do
                table.insert(stats, { row[1], row[2], row[3] or G.Green.Keypoints[1].Value })
            end

            return {
                UI.Panel(scope, "ItemDetails", 900, 0, 368, 538, {
                    UI.Header(
                        scope,
                        UI.Name(entry.Asset),
                        (info.Rarity or "") .. " " .. entry.Category,
                        12,
                        12,
                        344,
                        gradient
                    ),
                    UI.AssetPreview(scope, "ItemPreview", 16, 80, 336, 240, gradient, {
                        scope:AssetIcon({
                            Asset = entry.Asset,
                            Size = UDim2.fromOffset(160, 136),
                            Position = UDim2.fromOffset(88, 24),
                            AnchorPoint = Vector2.zero,
                            HideText = true,
                            HasShadow = false
                        }),
                        UI.Badge(scope, `Owned: {entry.Amount or 1}`, 100, 196, 136)
                    }),
                    UI.Stats(scope, stats, 16, 336, 336, 120, props.DeviceScale),
                    UI.Passive(
                        scope,
                        entry.Passive or "Item Information",
                        entry.PassiveDescription or info.Description or "",
                        16,
                        472,
                        336,
                        50,
                        props.DeviceScale
                    )
                }),
                UI.ActionButton(
                    scope,
                    props,
                    if entry.Equipped then "Equipped" else "Equip",
                    900,
                    558,
                    178,
                    G.Green,
                    function()
                        UI.Emit(props, "EquipItem", { Id = entry.Id, Asset = entry.Asset })
                    end,
                    {
                        Disabled = entry.Equipped or props.OnAction == nil or entry.Category ~= "Equipment"
                    }
                ),
                UI.ActionButton(scope, props, "Enhance", 1090, 558, 178, G.BrightPurple, function()
                    UI.Emit(props, "EnhanceItem", { Id = entry.Id, Asset = entry.Asset })
                end, { Disabled = props.OnAction == nil or entry.Category ~= "Equipment" })
            }
        end)
    }, {
        UI.Search(scope, search, "Search inventory...", 0, 8, 604),
        UI.Button(scope, "Sort", 616, 8, 208, G.Grey, function()
            sorter:set(if peek(sorter) == "Rarity" then "DisplayName" else "Rarity")
        end, { Height = 44, TextRole = "Card", Icon = UI.Images.Icons_26px.Filter })
    }, UI.Images.MenuIcons.ItemInventory)
end
