local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UI = require(script.Parent.UI)

local innerScope = Fusion.innerScope

local Components = {
    Visual = require(script.Parent.Visual),
    AssetInfo = require(Package.Components.Processors.Asset.AssetInfo),
    AlchemyCircle = require(Package.Components.Decals.AlchemyCircle),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks)
}

type Properties = {
    Data: { [any]: any },
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local data = props.Data
    local duoInfo = scope:AssetInfo(data.PreviewAssets.Duo)
    local clock = scope:OsClock(1 / 30)
    local intro = scope:Intro(8)

    local function brother(index: number, key: string, x: number, rotation: number)
        local info = scope:AssetInfo(data.PreviewAssets[key])
        local entry = scope:KeyOf(data.Requirements, index)
        return UI.Board(scope, {
            scope:Visual({
                Kind = "Unit",
                Asset = data.PreviewAssets[key],
                ModelAsset = data.PreviewModels[key],
                Size = UDim2.fromOffset(180, 202),
                Position = UDim2.fromOffset(-8, 0),
                CameraRotation = rotation,
                ModelFill = 0.98,
                HideCircle = true,
                GlowTransparency = 0.8,
                Gradient = props.Gradient
            }),
            UI.Heading(scope, info.DisplayName, {
                TextSize = 20,
                Size = UDim2.fromOffset(170, 26),
                Position = UDim2.fromOffset(-3, 202),
                TextXAlignment = Enum.TextXAlignment.Center
            }),
            UI.Caption(
                scope,
                scope:Computed(function(use)
                    local requirement = use(entry)
                    return `{math.min(requirement and use(requirement.Count) or 0, 1)} / 1 Collected`
                end),
                {
                    Size = UDim2.fromOffset(164, 24),
                    Position = UDim2.fromOffset(0, 228),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextGradient = Colors.Gradients.CutWhite
                }
            )
        }, {
            Name = "Ingredient_" .. key,
            Size = UDim2.fromOffset(164, 264),
            Position = UDim2.fromOffset(x, 28)
        })
    end

    local function operator(text: string, x: number, y: number)
        return UI.Heading(scope, text, {
            Size = UDim2.fromOffset(40, 40),
            Position = UDim2.fromOffset(x, y),
            TextSize = 30,
            TextXAlignment = Enum.TextXAlignment.Center,
            TextGradient = props.Gradient
        })
    end

    return UI.Board(scope, {
        UI.Caption(scope, "Bring the brothers together", {
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.fromOffset(380, 24),
            TextSize = 16
        }),
        brother(1, "Edward", 0, -math.pi / 12),
        brother(2, "Alphonse", 194, math.pi / 12),
        operator("+", 159, 126),
        operator("=", 366, 145),
        scope:SoftGlow({
            Size = UDim2.fromOffset(386, 386),
            Position = UDim2.fromOffset(573, 167),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageGradient = props.Gradient,
            ImageTransparency = 0.4,
            ZIndex = -20
        }),
        scope:AlchemyCircle({
            Size = UDim2.fromOffset(344, 344),
            Position = UDim2.fromOffset(573, 168),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageGradient = props.Gradient,
            ImageTransparency = 0.55,
            Rotation = scope:Computed(function(use)
                return (use(clock) * 3) % 360
            end),
            ZIndex = -10
        }),
        scope:DirectionalSpecks({
            Size = UDim2.fromOffset(320, 308),
            Position = UDim2.fromOffset(573, 154),
            Count = 12,
            Direction = -Vector2.yAxis,
            Gradient = props.Gradient,
            Transparency = 0.35,
            ClipsDescendants = true,
            ZIndex = -5
        }),
        scope:Visual({
            Kind = "Unit",
            Asset = data.PreviewAssets.Duo,
            ModelAsset = data.PreviewModels.Duo,
            Size = UDim2.fromOffset(318, 276),
            Position = scope:Lerp(UDim2.fromOffset(424, 38), UDim2.fromOffset(414, 12), intro),
            CameraRotation = math.pi / 12,
            ModelFill = 0.98,
            HideCircle = true,
            GlowTransparency = 1,
            Gradient = props.Gradient
        }),
        UI.Well(
            scope,
            UI.Stack(scope, {
                UI.Heading(scope, duoInfo.DisplayName, {
                    TextSize = 22,
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextGradient = props.Gradient
                }),
                UI.Caption(scope, "Evolved Duo · Traits Unlocked", {
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextTransparency = 0.15
                })
            }, {
                Name = "DuoNameplateContent",
                Size = UDim2.new(1, -24, 0, 0),
                Position = UDim2.fromOffset(12, 10),
                Padding = UDim.new(0, 2)
            }),
            {
                Name = "DuoNameplate",
                Size = UDim2.fromOffset(316, 66),
                Position = UDim2.fromOffset(415, 282),
                BackgroundTransparency = 0.22
            }
        ),
        UI.Panel(scope, {
            UI.Caption(scope, "+ Both evolution items", {
                Size = UDim2.new(1, -24, 0, 26),
                Position = UDim2.fromOffset(12, 8),
                TextSize = 16
            }),
            scope:ForPairs({ "EdwardItem", "AlphonseItem" }, function(use, scope: typeof(scope), index, key)
                local info = scope:AssetInfo(data.PreviewAssets[key])
                return index,
                    scope:Computed(function(use, scope: typeof(scope))
                        if not use(info.Info) then
                            return
                        end
                        return scope:Visual({
                            Kind = "Item",
                            DisplayMode = "Model",
                            Asset = data.PreviewAssets[key],
                            ModelAsset = data.PreviewModels[key],
                            Size = UDim2.fromOffset(68, 68),
                            Position = UDim2.fromOffset(220 + (index - 1) * 58, 0),
                            HideCircle = true,
                            GlowTransparency = 1
                        })
                    end)
            end),
            UI.Caption(scope, "Available from the event shop", {
                Size = UDim2.fromOffset(210, 20),
                Position = UDim2.fromOffset(12, 34),
                TextSize = 13,
                TextTransparency = 0.2
            })
        }, {
            Name = "EvolutionItems",
            Size = UDim2.fromOffset(358, 66),
            Position = UDim2.fromOffset(0, 282)
        })
    }, {
        Name = "KaijuEvolutionRecipe",
        Size = props.Size or UDim2.fromOffset(744, 350),
        Position = props.Position,
        LayoutOrder = props.LayoutOrder
    })
end
