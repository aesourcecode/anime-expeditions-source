local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview),
    Slot = require(Package.Components.Base.Slot),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats),
    GameUnitView = require(Package.Components.Game.GameUnitView)
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local exalted = scope:Value(true)
    local open = scope:Value(true)
    local equipment = scope:Computed(function(use)
        return {
            Asset = if use(exalted) then "KenpachiEquipment2" else "KenpachiEquipment",
            Stats = { { Type = 1, Value = 0.72 }, { Type = 1, Value = 0.8 } },
            Passives = { { Type = 1, Values = { 0.7 } }, { Type = 1, Values = { 0.6 } } }
        }
    end)
    local equipmentStates = scope:EquipmentProcessor({ Data = equipment })
    -- The Edit sheet dump predates this asset. Inject the verified live-sheet name/icon
    -- into this story only; never mutate shared mock data or production asset
    -- definitions.
    local originalName = equipmentStates.Name
    local originalImage = equipmentStates.Image
    equipmentStates = Utils.merge(equipmentStates, {
        Name = scope:Computed(function(use)
            return if use(exalted) then "Weathered Sword" else use(originalName)
        end),
        Image = scope:Computed(function(use)
            return if use(exalted) then "rbxassetid://79345767066010" else use(originalImage)
        end)
    })
    local gameData = scope:Computed(function(use)
        return {
            ID = "ExaltedEquipmentPreview",
            UnitID = "ExaltedEquipmentPreview",
            UnitData = { Asset = "KenpachiEVO", Level = 1, Stats = {}, EquipmentData = { use(equipment) } },
            EquipmentData = { use(equipment) },
            Upgrade = 0,
            MaxUpgrade = 10,
            Passives = {},
            Abilities = {},
            CurrentStats = { Damage = 201, SPA = 4.7, Range = 15.7, CritChance = 0, CritDamage = 110, Cost = 2000 },
            NextStats = { Damage = 340, SPA = 4.5, Range = 16.7, CritChance = 0, CritDamage = 110, Cost = 2750 }
        }
    end)
    local unitStates =
        Utils.merge(scope:GameUnitProcessor({ Data = gameData }), scope:GameUnitStatsProcessor({ Data = gameData }))
    unitStates.IsOwner = false
    unitStates.IsUpgradeable = false
    local targetSize = scope:PropertyOf(target, "AbsoluteSize")
    local canvas = scope:New "Frame" {
        Name = "ExaltedEquipmentPreview",
        Size = UDim2.fromOffset(1280, 800),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Colors.LightBlack,
        Parent = target,
        [Children] = {
            scope:New "UIScale" {
                Scale = scope:Computed(function(use)
                    local size = use(targetSize)
                    return math.min(size.X / 1280, size.Y / 800, 1)
                end)
            },
            scope:PrimaryButton({
                Name = "ToggleExalted",
                Position = UDim2.fromOffset(24, 20),
                Size = UDim2.fromOffset(270, 64),
                Text = scope:Switch(exalted)({ [true] = "Exalted Equipment", [false] = "Original Equipment" }),
                TextSize = 20,
                Gradient = Colors.Gradients.BrightPurple,
                [OnEvent("Activated")] = function()
                    exalted:set(not peek(exalted))
                end
            }),
            scope:PrimaryButton({
                Name = "TogglePreview",
                Position = UDim2.fromOffset(310, 20),
                Size = UDim2.fromOffset(170, 64),
                Text = scope:Switch(open)({ [true] = "Hide Preview", [false] = "Reopen" }),
                TextSize = 18,
                Gradient = Colors.Gradients.Grey,
                [OnEvent("Activated")] = function()
                    open:set(not peek(open))
                end
            }),
            scope:StyledTextLabel({
                Position = UDim2.fromOffset(1016, 32),
                Size = UDim2.fromOffset(240, 40),
                Text = "Preview Only",
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextSize = 14,
                TextTransparency = 0.25,
                TextXAlignment = Enum.TextXAlignment.Right
            }),
            scope:Computed(function(use, scope: typeof(scope))
                if not use(open) then
                    return nil
                end
                return scope:New "Frame" {
                    Name = "PreviewContent",
                    Position = UDim2.fromOffset(24, 100),
                    Size = UDim2.fromOffset(1232, 670),
                    BackgroundTransparency = 1,
                    [Children] = {
                        scope:EquipmentPreview({
                            Name = "EquipmentDetails",
                            Size = UDim2.fromOffset(440, 650),
                            EquipmentStates = equipmentStates,
                            HideActions = true
                        }),
                        scope:Slot({
                            Position = UDim2.fromOffset(470, 12),
                            Size = UDim2.fromOffset(120, 120),
                            AssetStates = equipmentStates,
                            EquipmentStates = equipmentStates,
                            Data = equipment,
                            Amount = 1,
                            HideTooltip = true
                        }),
                        scope:New "Frame" {
                            Name = "UpgradeWindowPreview",
                            Position = UDim2.fromOffset(460, 150),
                            Size = UDim2.fromOffset(750, 510),
                            BackgroundTransparency = 1,
                            Interactable = false,
                            [Children] = scope:GameUnitView({ UnitStates = unitStates, Visible = true })
                        }
                    }
                }
            end)
        }
    }
    return function()
        scope:doCleanup()
    end
end
