local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    DraggableSlot = require(Package.Components.Base.Slot.Draggable),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    PlayerExpBar = require(Package.Components.HUD.BottomHUD.PlayerExpBar),
    Message = require(Package.Components.HUD.Message),
    YenMessage = require(Package.Components.HUD.Game.YenMessage),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = ThemedBlock.Properties & {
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

    local equippedFishingRod = { Asset = "StarterRod" }

    local slotTable = scope:Computed(function(use, scope: typeof(scope))
        local equippedFishingRod = use(equippedFishingRod)
        return {
            ["1"] = equippedFishingRod
        }
    end)

    -- Functions
    local function onEquipRod()
        Actions.Fishing_EquipRod()
    end

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            props.Content,

            FishingRod = scope:Slot({
                Size = props.SlotSize,
                Data = equippedFishingRod,
                Equipped = true,
                Outlined = true,

                [OnEvent("Activated")] = onEquipRod
            })
        }
    }))
end
