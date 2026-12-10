local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fixtures = require(script.Fixtures)
local Fusion = require("@packages/Fusion")
local Loadout = require(Package.Components.Prompts.UnitTeams.Loadout)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    Menu = require(Package.Components.Base.Menu),
    TeamsContent = require(Package.Components.Prompts.UnitTeams.Content),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkTag = require(Package.Components.Labels.DarkTag),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target: Instance, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- All edits stay in fresh story data.
    local fixture = scope:Value(Fixtures.Create())
    local visible = scope:Value(true)
    local busy = scope:Value(false)
    local compact = scope:Value(false)
    local status = scope:Value("Preview · Saving and using teams changes only this story.")
    local rootSize = scope:Value(Vector2.new(1440, 1000))
    local scale = scope:Computed(function(use)
        local size = use(rootSize)
        local fit = math.min((size.X - 40) / 1240, (size.Y - 120) / 768)
        return math.max(0.1, math.min(fit, if use(compact) then 0.65 else 1))
    end)

    local screenGui = if target:IsA("ScreenGui") then target else target:FindFirstAncestorWhichIsA("ScreenGui")
    local promptStackOrder = math.max(2, (if screenGui then screenGui.DisplayOrder else 0) - 5000 + 1)

    -- Story callbacks mirror the established save/load contract, without remotes.
    local function save(index, includeEquipment)
        local data = peek(fixture)
        local teams = table.clone(data.Teams)
        local previous = teams[tostring(index)] or {}
        local equipment = {}
        local emptyEquipment = {}
        local units = {}
        for slot, id in data.Hotbar do
            local unit = data.Units[id]
            if unit then
                units[slot] = id
                if includeEquipment then
                    Loadout.StoreEquipment(
                        { Equipment = equipment, EmptyEquipment = emptyEquipment },
                        tonumber(slot),
                        unit.Equipment or {},
                        unit,
                        Dependencies.Information
                    )
                end
            end
        end
        teams[tostring(index)] = {
            Name = previous.Name or `Team #{index}`,
            Units = units,
            Equipment = equipment,
            EmptyEquipment = emptyEquipment
        }
        local nextData = table.clone(data)
        nextData.Teams = teams
        fixture:set(nextData)
        status:set(if includeEquipment
            then `Saved current team and equipment to Team #{index}.`
            else `Saved current team without equipment to Team #{index}.`)
    end
    local function load(index, includeEquipment)
        local data = peek(fixture)
        local team = data.Teams[tostring(index)] or {}
        local nextData = table.clone(data)
        nextData.Units = {}
        for id, unit in data.Units do
            local nextUnit = table.clone(unit)
            nextUnit.Equipment = table.clone(unit.Equipment or {})
            nextData.Units[id] = nextUnit
        end
        nextData.Hotbar = {}
        for slot, id in team.Units or {} do
            if data.Units[id] then
                nextData.Hotbar[slot] = id
            end
        end
        if includeEquipment then
            for slot = 1, 6 do
                local id = nextData.Hotbar[tostring(slot)]
                local unit = id and nextData.Units[id]
                if unit then
                    for equipmentSlot, empty in Loadout.ReadSlot(team.EmptyEquipment, slot) or {} do
                        if empty then
                            unit.Equipment[tostring(equipmentSlot)] = nil
                        end
                    end
                end
            end
            for slot = 1, 6 do
                local id = nextData.Hotbar[tostring(slot)]
                local unit = id and nextData.Units[id]
                if not unit then
                    continue
                end
                for equipmentSlot, equipmentId in (team.Equipment or {})[tostring(slot)] or {} do
                    if not data.Equipment[equipmentId] then
                        continue
                    end
                    for _, owner in nextData.Units do
                        for previousSlot, previousId in owner.Equipment do
                            if previousId == equipmentId then
                                owner.Equipment[previousSlot] = nil
                            end
                        end
                    end
                    unit.Equipment[tostring(equipmentSlot)] = equipmentId
                end
            end
        end
        fixture:set(nextData)
        status:set(if includeEquipment
            then `Using Team #{index} with its saved equipment.`
            else `Using Team #{index}. Units kept their current equipment.`)
    end
    local function editSlot(index, edit)
        local data = peek(fixture)
        local team = data.Teams[tostring(index)] or { Name = `Team #{index}` }
        local updated, reason = Loadout.ApplyEdit(team, data.Units, data.Equipment, edit, 6, Dependencies.Information)
        if not updated then
            return false, reason
        end
        local nextData = table.clone(data)
        nextData.Teams = table.clone(data.Teams)
        nextData.Teams[tostring(index)] = updated
        fixture:set(nextData)
        status:set(`Slot {edit.Slot} saved in {updated.Name}. Use Team to equip it.`)
        return true
    end
    local function rename(index, name)
        local data = peek(fixture)
        local nextData = table.clone(data)
        nextData.Teams = table.clone(data.Teams)
        local team = table.clone(data.Teams[tostring(index)] or {})
        team.Name = name
        nextData.Teams[tostring(index)] = team
        fixture:set(nextData)
        status:set(`Renamed Team #{index} in this preview.`)
        return true
    end

    scope:New "Frame" {
        Name = "TeamsStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(18, 18, 18),
        Parent = target,
        [Out("AbsoluteSize")] = rootSize,

        [Children] = {
            Toolbar = scope:Block({
                Size = UDim2.new(1, -24, 0, 36),
                Position = UDim2.fromOffset(12, 8),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                ZIndex = 10,

                [Children] = {
                    scope:ForPairs(
                        { "Full", "Empty", "Missing", "Long Name" },
                        function(use, scope: typeof(scope), index, scenario)
                            return index,
                                scope:PrimaryButton({
                                    Size = UDim2.fromOffset(106, 34),
                                    Text = scenario,
                                    TextSize = 16,
                                    LayoutOrder = index,

                                    [OnEvent("Activated")] = function()
                                        fixture:set(Fixtures.Create(scenario))
                                        busy:set(false)
                                        visible:set(true)
                                        status:set(`{scenario} preview reset.`)
                                    end
                                })
                        end
                    ),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(110, 34),
                        Text = "Busy",
                        TextSize = 16,
                        LayoutOrder = 5,

                        [OnEvent("Activated")] = function()
                            busy:set(not peek(busy))
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(110, 34),
                        Text = "Small View",
                        TextSize = 16,
                        LayoutOrder = 6,

                        [OnEvent("Activated")] = function()
                            compact:set(not peek(compact))
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(110, 34),
                        Text = "Reopen",
                        TextSize = 16,
                        LayoutOrder = 7,

                        [OnEvent("Activated")] = function()
                            visible:set(true)
                        end
                    })
                }
            }),
            Canvas = scope:New "Frame" {
                Size = UDim2.new(1, 0, 1, -100),
                Position = UDim2.fromOffset(0, 60),
                BackgroundTransparency = 1,

                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if not use(visible) then
                        return nil
                    end
                    return scope:Menu({
                        Size = UDim2.fromOffset(1240, 768),
                        Title = "Unit Teams",
                        Gradient = Colors.Gradients.BrightPurple,
                        DeviceScale = scale,
                        OnClose = function()
                            visible:set(false)
                        end,

                        [Children] = scope:TeamsContent({
                            TeamData = scope:KeyOf(fixture, "Teams"),
                            UnitData = scope:KeyOf(fixture, "Units"),
                            EquipmentData = scope:KeyOf(fixture, "Equipment"),
                            HotbarData = scope:KeyOf(fixture, "Hotbar"),
                            Busy = busy,
                            UIScale = scale,
                            PromptStackOrder = promptStackOrder,
                            OnSave = save,
                            OnEdit = editSlot,
                            OnLoad = load,
                            OnRename = rename,
                            OnUnitSelected = function(id)
                                status:set(`Selected {id}; hover equipment to inspect its native tooltip.`)
                            end
                        })
                    })
                end)
            },
            Status = scope:DarkTag({
                Size = UDim2.new(),
                Position = UDim2.new(0.5, 0, 1, -20),
                AnchorPoint = Vector2.new(0.5, 0.5),
                HorizontalPadding = UDim.new(0, 12),
                VerticalPadding = UDim.new(0, 6),
                Text = status,
                TextSize = 14,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
            })
        }
    }
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
