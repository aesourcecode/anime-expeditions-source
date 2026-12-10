local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    HotbarSlot = require(Package.Components.Gamemodes.VillainInvasion.HotbarSlot),
    VillainEnemyProcessor = require(Package.Components.Gamemodes.VillainInvasion.EnemyProcessor)
}

type Properties = {
    OnSlotActivated: ((slotIndex: number) -> nil)?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local hotbarSlots = scope:KeyOf(Dependencies.HotbarState, "Slots")

    return scope:Block({
        Size = props.Size or UDim2.new(1, 0, 0, 120),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            Slots = scope:ForPairs(scope:StableKeys(hotbarSlots), function(use, scope: typeof(scope), index: number)
                -- States
                local slotData = scope:KeyOf(hotbarSlots, tostring(index))
                local enemyStates = scope:VillainEnemyProcessor(slotData)

                -- Functions
                local function onSlotActivated()
                    Actions.VillainInvasion_SpawnEnemy(peek(enemyStates.Variant))
                end
                scope:BindInputBegan("HotbarSlot" .. index, function()
                    onSlotActivated()
                end)

                return index,
                    scope:HotbarSlot({
                        Size = UDim2.fromOffset(108, 108),
                        Asset = enemyStates.Asset,
                        Cost = enemyStates.PlacementCost,
                        SlotNumber = index,
                        Inputs = {
                            MouseLeftButton = {
                                Text = "Spawn Enemy",
                                TagText = scope:Computed(function(use, scope: typeof(scope))
                                    local cost = use(enemyStates.PlacementCost) or 0
                                    return Constants.Yen .. Utils.formatNumber(cost)
                                end),
                                Gradient = Colors.Gradients.Yen
                            }
                        },
                        EnemyStates = enemyStates,
                        LayoutOrder = index,

                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                        [OnEvent("Activated")] = onSlotActivated
                    })
            end)
        }
    })
end
