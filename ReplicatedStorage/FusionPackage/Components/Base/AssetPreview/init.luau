local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Construct = require(Package.State.Construct)
local UnitPreview = require(Package.Components.Menu.UnitInventory.UnitPreview)
local Components = {
    ItemPreview = require(Package.Components.Menu.ItemInventory.ItemPreview),
    SkinPreview = require(Package.Components.Menu.ItemInventory.SkinPreview),
    MountPreview = require(Package.Components.Menu.ItemInventory.MountPreview),
    EmotePreview = require(Package.Components.Menu.ItemInventory.EmotePreview),
    PortalPreview = require(Package.Components.Menu.ItemInventory.PortalPreview),
    EquipmentPreview = require(Package.Components.Menu.ItemInventory.EquipmentPreview),
    AccessoryPreview = require(Package.Components.Menu.ItemInventory.AccessoryPreview),
    UnitPreview = require(Package.Components.Menu.UnitInventory.UnitPreview),
    AssetPreview = require(Package.Components.Base.AssetPreview.Default)
}
local Constructors = {
    Unit = Components.UnitPreview,
    Skin = Components.SkinPreview,
    Mount = Components.MountPreview,
    Emote = Components.EmotePreview,
    Portal = Components.PortalPreview,
    Equipment = Components.EquipmentPreview,
    Accessory = Components.AccessoryPreview,
    Default = Components.AssetPreview
}

export type Properties = UnitPreview.Properties & Construct.Properties & {
    AssetType: Fusion.UsedAs<string>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local constructor = scope:Switch(props.AssetType)(Constructors)
    return scope:Construct(constructor, props)
end
