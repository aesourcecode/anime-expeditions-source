local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Presentation = require(Package.Content.EquipmentPresentation)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    TraitIcon = require(Package.Components.Icons.Trait),
    ElementIcon = require(Package.Components.Icons.Element),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitCosmeticEquipped = require(Package.Components.Processors.Asset.UnitCosmeticEquipped),
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    HotbarLayout = require(Package.Components.Base.Slot.Unit.HotbarLayout),
    InventoryLayout = require(Package.Components.Base.Slot.Unit.InventoryLayout),
    LabeledLayout = require(Package.Components.Base.Slot.Unit.LabeledLayout)
}

type Properties = {
    UnitStates: UnitProcessor.State?,
    AssetStates: AssetDataProcessor.State,

    DisplayType: Fusion.UsedAs<"Hotbar" | "Inventory" | "Labeled" | "Textless">,
    Selected: Fusion.UsedAs<boolean>,
    Disabled: Fusion.UsedAs<boolean>?,
    Fusing: Fusion.UsedAs<boolean>?,
    Claimed: Fusion.UsedAs<boolean>?,
    Animated: Fusion.UsedAs<boolean>?,
    Hidden: Fusion.UsedAs<boolean>?,
    HideIcons: Fusion.UsedAs<boolean>?,
    OnModelCreated: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    HoverSpring = 0
}

local function inventoryUnitStates(scope: Fusion.Scope, assetStates: AssetDataProcessor.State, allowViewport: boolean)
    local scope = innerScope(scope, Fusion, State, Components)

    local skinId = scope:KeyOf(assetStates.Data, "Skin")
    local forcedSkin = scope:KeyOf(assetStates.Data, "SkinName")
    local skinName = scope:Computed(function(use, scope: typeof(scope))
        local forcedSkin = use(forcedSkin)
        if forcedSkin then
            return forcedSkin
        end
        local id = use(skinId)
        if not id then
            return
        end
        local data = use(Dependencies.SkinData)
        if typeof(data) ~= "table" then
            return
        end
        local entry = use(data[id])
        return entry and entry.Asset
    end)

    local accessoryId = scope:KeyOf(assetStates.Data, "Accessory")
    local accessoryName = scope:Computed(function(use, scope: typeof(scope))
        local id = use(accessoryId)
        if not id then
            return
        end
        local data = use(Dependencies.AccessoryData)
        if typeof(data) ~= "table" then
            return
        end
        local entry = use(data[id])
        return entry and entry.Asset
    end)

    local trait = scope:Computed(function(use, scope: typeof(scope))
        if use(Shared.IsTraitless) then
            return
        end
        local data = use(assetStates.Data)
        return data and data.Trait
    end)

    -- Inventory portraits can use the existing lightweight delivery path. Accessories and
    -- custom model callbacks retain their full source hierarchy.
    local modelRepresentation = if allowViewport
        then scope:Computed(function(use)
            if not use(accessoryId) and not use(accessoryName) then
                return "Viewport"
            end
        end)
        else nil
    local unitModel = scope:AssetModel(
        assetStates.Asset,
        scope:Computed(function(use, scope: typeof(scope))
            return {
                Shiny = use(assetStates.Shiny),
                Skin = use(skinName),
                Transformation = use(assetStates.Transformation)
            }
        end),
        modelRepresentation
    )
    local isEvolved = scope:Computed(function(use, scope: typeof(scope))
        local unitName = use(assetStates.Asset)
        return Dependencies.Information.Evolutions:IsEvolvedUnit(unitName)
    end)

    return Utils.merge(assetStates, {
        HasUnit = assetStates.HasAsset,
        UnitData = assetStates.Data,
        Model = unitModel,
        Element = scope:KeyOf(assetStates.Info, "Element"),
        Trait = trait,
        Level = scope:KeyOf(assetStates.Data, "Level"),
        Training = scope:KeyOf(assetStates.Data, "InTrainingGrounds"),
        IsEvolved = isEvolved,

        Skin = skinName,
        Accessory = accessoryName
    })
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local isAnimated = scope:Fallback(props.Animated, true)
    local unitStates = props.UnitStates
    if not unitStates then
        if peek(props.DisplayType) == "Inventory" then
            local assetStates = props.AssetStates or {}
            unitStates = inventoryUnitStates(scope, Utils.merge(props, assetStates), props.OnModelCreated == nil)
        else
            unitStates = scope:UnitProcessor(props)
        end
    end

    local slotGradient = scope:Computed(function(use)
        local data = use(unitStates.UnitData) or use(unitStates.Data) or {}
        local appearance = Presentation.FindEquipped(use(data.EquipmentData), nil, use)
        if not appearance then
            local equipment = use(data.Equipment)
            if equipment and next(equipment) then
                appearance = Presentation.FindEquipped(equipment, use(Dependencies.EquipmentData), use)
            end
        end
        return appearance and appearance.SlotGradient or use(unitStates.Gradient)
    end)

    local hasElement = scope:IsValid(unitStates.Element)
    local hasTrait = scope:IsValid(unitStates.Trait)
    local isCosmeticEquipped = scope:UnitCosmeticEquipped(unitStates.ID)

    local layoutContent = scope:Computed(function(use, scope: typeof(scope))
        local displayType = use(props.DisplayType)

        if displayType == "Hotbar" then
            return scope:HotbarLayout(Utils.merge(props, {
                UnitStates = unitStates
            }))
        elseif displayType == "Inventory" then
            return scope:InventoryLayout(Utils.merge(props, {
                UnitStates = unitStates
            }))
        elseif displayType ~= "Textless" then
            return scope:LabeledLayout(Utils.merge(props, {
                UnitStates = unitStates
            }))
        end
    end)

    -- Styling
    local imageTransparency = props.ImageTransparency or 0

    local component = {
        Gradient = slotGradient,
        Name = scope:TKeyOf(layoutContent, { "Name" }, unitStates.Name),
        Text = scope:KeyOf(layoutContent, "Text"),

        Header = scope:TKeyOf(
            layoutContent,
            { "Header" },
            scope:Computed(function(use, scope: typeof(scope))
                if props.DisplayType == "Textless" then
                    return
                end

                local level = use(unitStates.Level)
                if type(level) == "number" then
                    return `Lvl {Utils.formatNumber(level)}`
                end
                return level or ""
            end)
        ),

        Content = {
            scope:KeyOf(layoutContent, "Content"),

            Viewport = scope:ModelDisplay({
                Size = scope:Lerp(UDim2.fromScale(0.96, 0.92), UDim2.fromScale(1.02, 1.2), props.HoverSpring),
                Position = UDim2.fromScale(0.5, 0.94),
                AnchorPoint = Vector2.new(0.5, 1),
                Model = unitStates.Model,
                ModelOffset = unitStates.ViewportOffset,
                CameraOffset = scope:Lerp(Vector3.new(0, 1.45, -3.75), Vector3.new(0, 1.55, -2.5), props.HoverSpring),
                Accessory = unitStates.Accessory,
                Animated = isAnimated,
                AnimationSpeed = props.AnimationSpeed,
                AnimationTimePosition = props.AnimationTimePosition,
                ImageTransparency = scope:Computed(function(use)
                    local imageTransparency = use(imageTransparency)
                    if use(unitStates.IsPhantom) then
                        imageTransparency = math.lerp(imageTransparency, 1, 0.25)
                    end
                    return imageTransparency
                end),
                ImageColor3 = scope:TKeyOf(
                    layoutContent,
                    { "ViewportColor" },
                    scope:Computed(function(use, scope: typeof(scope))
                        if use(unitStates.IsPhantom) then
                            return Colors.PhantomCyan:Lerp(Colors.White, 0.5)
                        end
                        if use(props.Hidden) then
                            return Colors.Black
                        end
                        if use(props.Disabled) or use(props.Claimed) then
                            return Colors.Gray
                        end
                        return Colors.White
                    end)
                ),
                GradientTransparency = NumberSequence.new(0),
                OnModelCreated = props.OnModelCreated,
                HasShadow = false,
                ZIndex = 4
            }),
            Shiny = scope:Computed(function(use, scope: typeof(scope))
                if not use(unitStates.Shiny) then
                    return
                end

                return scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 0.25,
                    ZIndex = 4,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = Constants.CornerRadius.Slot
                        },
                        scope:GradientShine({
                            Color = unitStates.Gradient,
                            Speed = 0.5,
                            Interval = 1,
                            Rotation = 45
                        })
                    }
                }
            end),
            Phantom = scope:Computed(function(use, scope: typeof(scope))
                if not use(unitStates.IsPhantom) then
                    return
                end

                return {
                    scope:Stroke({
                        Thickness = 3,
                        Color = Colors.PhantomCyan,
                        Transparency = 0.5,
                        CornerRadius = Constants.CornerRadius.Slot,
                        ZIndex = -100
                    })
                }
            end)
        },
        Inner = {
            scope:KeyOf(layoutContent, "Inner"),

            Icons = scope:Block({
                Size = UDim2.fromScale(0.275, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(1, 0),
                AnchorPoint = Vector2.xAxis,
                Padding = UDim.new(0.025, 0),
                ZIndex = 5,

                [Children] = {
                    Element = scope:ElementIcon({
                        Size = UDim2.fromScale(1, 1),
                        Element = unitStates.Element,
                        Animated = false,
                        HasGlow = false,
                        Visible = hasElement,
                        LayoutOrder = 10
                    }),
                    Trait = scope:TraitIcon({
                        Size = UDim2.fromScale(1, 1),
                        Trait = unitStates.Trait,
                        Animated = false,
                        HasGlow = false,
                        Visible = hasTrait,
                        LayoutOrder = 20
                    })
                }
            })
        },
        Outer = {
            scope:KeyOf(layoutContent, "Outer"),

            Evolved = scope:Computed(function(use, scope: typeof(scope))
                if not use(unitStates.IsEvolved) then
                    return
                end

                local gradient = scope:Output(Utils.overlay, unitStates.Gradient)

                return scope:Image({
                    Size = UDim2.fromOffset(43, 21),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Position = UDim2.fromScale(0.5, 0.96),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Image = "rbxassetid://96747454337289",
                    ZIndex = 4,

                    [Children] = scope:New "UIGradient" {
                        Color = scope:ScrollingGradient({
                            ColorSequence = gradient
                        })
                    }
                })
            end)
        },
        LeftIcons = {
            Cosmetic = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HideIcons) or not use(isCosmeticEquipped) then
                    return
                end

                return scope:Icon_26px({
                    Icon = Images.Icons_26px.Sparkle,
                    ImageGradient = Colors.Gradients.BrightPurple,
                    LayoutOrder = 20
                })
            end)
        }
    }

    -- debug.profileend()
    return component
end
