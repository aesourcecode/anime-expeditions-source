local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    ResurrectionProcessor = require(Package.Components.Gamemodes.IchigoResurrection.Processor),
    ResurrectionPulse = require(Package.Components.Gamemodes.IchigoResurrection.SlotPulse),
    FirstMatchGuideHint = require(Package.Components.Game.FirstMatchGuide.HintOutline),
    Slot = require(Package.Components.Base.Slot),
    DraggableSlot = require(Package.Components.Base.Slot.Draggable),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    PlayerExpBar = require(Package.Components.HUD.BottomHUD.PlayerExpBar),
    Message = require(Package.Components.HUD.Message),
    YenMessage = require(Package.Components.HUD.Game.YenMessage),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    TutorialStep = require(Package.Components.Processors.TutorialStep)
}

export type Properties = StyledBlock.Properties & {
    SlotSize: Fusion.UsedAs<UDim2>?,
    OnSlotActivated: ((slotIndex: number, assetData: Types.UnitData?, assetId: Types.UnitID?) -> nil)?,
    OnSlotSwapped: ((from: number, to: number) -> ())?,
    BindActions: boolean?
}
local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    SlotSize = UDim2.fromOffset(108, 108),
    BindActions = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local resurrection = scope:ResurrectionProcessor()
    local localUserId = if Players.LocalPlayer then Players.LocalPlayer.UserId else nil
    local selectedHotbarIndex = scope:GetState("SelectedHotbarIndex")
    local replacingUnit = scope:GetState("ReplacingHotbarUnit")
    local isReplacingUnit = scope:IsValid(replacingUnit)

    local hotbarSlots = scope:KeyOf(Dependencies.HotbarState, "Slots")
    local _isPlacementAllowed = scope:KeyOf(Dependencies.HotbarState, "PlacementAllowed")
    local isSlotDraggingEnabled = scope:TKeyOf(Dependencies.HotbarState, { "SlotDraggingEnabled" }, false)
    local isUnitManagementAllowed = scope:KeyOf(Dependencies.HotbarState, "UnitManagement")
    local requiredLevels = scope:KeyOf(Dependencies.HotbarState, "SlotLevels")
    local playerLevel = scope:KeyOf(Dependencies.PlayerData, "Level")
    local tutorialStep = scope:TutorialStep()
    local firstMatchGuide = scope:GetState("FirstMatchGuide")

    local eventId = scope:KeyOf(Dependencies.GameState, "Parameters", "EventId")
    local _eventInfo = scope:KeyOf(Dependencies.Information.Events, eventId)

    local maxSlots = scope:Fallback(scope:KeyOf(Dependencies.HotbarState, "MaxSlots"), 6)
    local slotTable = scope:Computed(function(use, scope: typeof(scope))
        local maxSlots = use(maxSlots)
        return table.create(maxSlots, true)
    end)
    local hasFreeSlot = scope:Computed(function(use, scope: typeof(scope))
        local hotbarSlots = use(hotbarSlots) or {}
        local maxSlots = use(maxSlots)
        local requiredLevels = use(requiredLevels) or {}
        local playerLevel = use(playerLevel)

        for slotIndex = 1, maxSlots do
            local slotIndex = tostring(slotIndex)
            local requiredLevel = requiredLevels[slotIndex] or 0
            if requiredLevel > playerLevel then
                continue
            end

            local slotData = hotbarSlots[slotIndex]
            if not slotData then
                return true
            end
        end
        return false
    end)

    local function hasSameUnit(unitName: string)
        local playerData = peek(Dependencies.PlayerData) or {}
        local playerUnitData = playerData.UnitData

        local hotbarSlots = peek(hotbarSlots) or {}
        local maxSlots = peek(maxSlots)
        local requiredLevels = peek(requiredLevels) or {}
        local playerLevel = peek(playerLevel)

        for slotIndex = 1, maxSlots do
            local slotIndex = tostring(slotIndex)
            local requiredLevel = requiredLevels[slotIndex] or 0
            if requiredLevel > playerLevel then
                continue
            end

            local slotData = hotbarSlots[slotIndex]
            local unitId = slotData and slotData.ID
            local unitData = playerUnitData[unitId]

            if unitData and unitData.Asset == unitName then
                return true
            end
        end
        return false
    end

    -- Functions
    if props.BindActions then
        scope:BindAction("Hotbar_EquipUnit", function(assetId: string, assetName: string)
            if peek(hasFreeSlot) or hasSameUnit(assetName) then
                Actions.EquipUnit(assetId)
            else
                replacingUnit:set(assetId)
            end
        end)
        scope:BindAction("ReplaceEquippedUnit", function(assetId: string)
            replacingUnit:set(assetId)
        end)
    end

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            HideGui = scope:Computed(function(use, scope: typeof(scope))
                if use(isReplacingUnit) then
                    Actions.HideGui({ "BottomHUD" })

                    table.insert(scope, function()
                        Actions.ShowGui()
                    end)
                end
            end),
            Slots = scope:ForPairs(slotTable, function(use, scope: typeof(scope), index: number)
                -- States
                local slotData = scope:KeyOf(hotbarSlots, tostring(index))
                local requiredLevel = scope:KeyOf(requiredLevels, tostring(index))
                local costOverride = scope:KeyOf(slotData, "PlacementCost")

                local assetType = scope:Fallback(scope:KeyOf(slotData, "AssetType"), "Unit")
                local assetStates = scope:AssetDataProcessor({
                    ID = scope:KeyOf(slotData, "ID"),
                    Asset = scope:KeyOf(slotData, "Asset"),
                    Data = scope:KeyOf(slotData, "Data"),
                    AssetType = assetType
                })
                local isDisabled = scope:KeyOf(slotData, "Disabled")
                local isSelected = scope:IsEqual(selectedHotbarIndex, index)
                local isRevealed = scope:Computed(function(use)
                    local guide = use(firstMatchGuide)
                    if guide and guide.Action == "Place" and guide.SlotIndex == index then
                        return true
                    end
                    local element = if use(Shared.IsInGame) then `HotbarSlot{index}` else "Hotbar"
                    return TutorialHUD.IsRevealed(use(tutorialStep), element)
                end)

                local hasSufficientLevel = scope:Computed(function(use, scope: typeof(scope))
                    local requiredLevel = use(requiredLevel) or 0
                    local playerLevel = use(playerLevel) or 0
                    return playerLevel >= requiredLevel
                end)

                -- Styling
                local effectContainer = scope:Value()

                -- Functions
                local function onSlotRightClicked()
                    if peek(assetStates.HasAsset) and peek(isUnitManagementAllowed) then
                        Actions.UnequipUnit(peek(assetStates.ID))
                    end
                end
                local function onSlotActivated()
                    if props.OnSlotActivated and not peek(isDisabled) then
                        props.OnSlotActivated(index, peek(assetStates.Data), peek(assetStates.ID))
                    end
                end
                scope:BindInputBegan("HotbarSlot" .. index, function()
                    if not peek(props.Visible) or not peek(isRevealed) then
                        return
                    end
                    scope:PlaySound("Click2", 0.1)
                    onSlotActivated()
                end)

                -- Equip Effect
                local function equipEffect()
                    scope:SparkleRing({
                        Size = UDim2.fromScale(1.5, 1.5),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = scope:Output(Utils.overlay, assetStates.Gradient),
                        Parent = effectContainer
                    })
                end
                local function onSlotChanged()
                    local assetId = peek(assetStates.ID)
                    local asset = peek(assetStates.Asset)
                    if not assetId and not asset then
                        return
                    end

                    Utils.debounceCall(0.1, false, equipEffect)
                end
                scope:Observer(assetStates.Asset):onChange(onSlotChanged)
                scope:Observer(assetStates.ID):onChange(onSlotChanged)

                return index,
                    scope:DraggableSlot({
                        Size = props.SlotSize,
                        DisplayType = "Hotbar",
                        AssetType = "Unit",
                        AssetStates = assetStates,
                        Cost = costOverride,
                        SlotNumber = index,
                        Inputs = scope:Computed(function(use, scope: typeof(scope))
                            if not use(isDisabled) then
                                local action = scope:Switch(assetStates.Type)({
                                    Default = "Use",
                                    Unit = scope:Switch(isSelected)({
                                        [false] = "Select",
                                        [true] = "Unselect"
                                    })
                                })

                                return {
                                    MouseLeftButton = {
                                        Text = scope:Output(string.format, "%s %s", action, assetStates.DisplayType)
                                    }
                                }
                            end
                        end),
                        Disabled = isDisabled,
                        Selected = isSelected,
                        HideIcons = true,
                        Visible = isRevealed,
                        LayoutOrder = index,

                        DragID = "HotbarUnit",
                        DragSource = "Hotbar",
                        FloatingDrag = true,
                        AcceptedDragIDs = { InventoryUnit = true },
                        DropEnabled = scope:And(isUnitManagementAllowed, hasSufficientLevel, scope:Not(isDisabled)),
                        DropHint = "Equip to Slot",
                        DraggingEnabled = scope:Computed(function(use)
                            return (use(isUnitManagementAllowed) or use(isSlotDraggingEnabled))
                                and use(hasSufficientLevel)
                                and not use(isDisabled)
                        end),
                        SwappingEnabled = isUnitManagementAllowed,
                        OnDragEndedOn = function(slotParameters)
                            if
                                not peek(isUnitManagementAllowed)
                                or not peek(hasSufficientLevel)
                                or peek(isDisabled)
                            then
                                return
                            end

                            local from = slotParameters.SlotNumber
                            local slots = peek(hotbarSlots) or {}
                            if slotParameters.DragSource == "Inventory" then
                                local unitId = slotParameters.ID
                                local units = peek(Dependencies.UnitData) or {}
                                if not unitId or not peek(units[unitId]) then
                                    return
                                end
                                for slotIndex, slot in slots do
                                    if slot.ID == unitId then
                                        from = tonumber(slotIndex)
                                        break
                                    end
                                end
                                if not from then
                                    Actions.EquipUnit(unitId, tostring(index))
                                    return
                                end
                            end

                            local sourceSlot = from and slots[tostring(from)]
                            if
                                from ~= index
                                and sourceSlot
                                and sourceSlot.ID == slotParameters.ID
                                and props.OnSlotSwapped
                            then
                                props.OnSlotSwapped(from, index)
                            end
                        end,

                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                        [OnEvent("Activated")] = onSlotActivated,
                        [OnEvent("MouseButton2Click")] = onSlotRightClicked,

                        InnerChildren = {
                            Resurrection = scope:ResurrectionPulse({
                                State = resurrection,
                                SlotIndex = index,
                                OwnerUserId = localUserId
                            }),
                            FirstMatchGuide = scope:FirstMatchGuideHint({
                                Action = "Place",
                                SlotIndex = index
                            }),
                            InsufficientLevel = scope:Computed(function(use, scope: typeof(scope))
                                if not use(hasSufficientLevel) then
                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = 0.5,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 4),
                                        ZIndex = 10,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = Constants.CornerRadius.Slot
                                            },
                                            scope:Icon_26px({
                                                Icon = Images.Icons_26px.Locked,
                                                ImageTransparency = 0.25
                                            }),
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0.2),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    local requiredLevel = use(requiredLevel) or 0
                                                    return `Level {requiredLevel}`
                                                end),
                                                TextScaled = true,
                                                TextTransparency = 0.25,
                                                TextXAlignment = Enum.TextXAlignment.Center,
                                                LayoutOrder = 10
                                            })
                                        }
                                    })
                                end
                            end),
                            EffectContainer = scope:Sizeless({
                                ZIndex = 100,
                                [Children] = effectContainer:set(scope:Frame({
                                    Size = UDim2.fromScale(1, 1)
                                }))
                            })
                        },
                        [Children] = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(isReplacingUnit) and use(hasSufficientLevel) then
                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(96, 56),
                                        Position = UDim2.new(0.5, 0, 0, -16),
                                        AnchorPoint = Vector2.new(0.5, 1),
                                        Icon = Images.Icons_26px.Change,
                                        Gradient = Colors.Gradients.Green,

                                        [OnEvent("Activated")] = function()
                                            Actions.EquipUnit(peek(replacingUnit), tostring(peek(index)))
                                            replacingUnit:set(nil)
                                        end
                                    })
                                end
                            end)
                        }
                    })
            end)
        }
    }))
end
