local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    CanvasHealthBar = require(Package.Components.Base.Bar.CanvasHealthBar),
    DecayedHealthBar = require(Package.Components.Base.Bar.CanvasHealthBar.Decayed),
    StatusEffects = require(Package.Components.Base.Bar.EnemyHealth.StatusEffects),
    ShieldIcon = require(Package.Components.Base.Bar.EnemyHealth.ShieldIcon),
    Modifiers = require(Package.Components.Base.Bar.EnemyHealth.Modifiers),
    Resistances = require(Package.Components.Base.Bar.EnemyHealth.Resistances),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    EnemyTooltip = require(Package.Components.Tooltips.AssetTooltip.Enemy),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    GradientShine = require(Package.Components.Effects.GradientShine),
    SettingProcessor = require(Package.Components.Processors.Setting),
    ThresholdIcon = require(script.ThresholdIcon),
    ShieldBar = require(script.ShieldBar)
}

type Properties = Block.Properties & {
    EnemyStates: { [string]: Fusion.UsedAs<any> },
    HealthColor: Fusion.UsedAs<Color3>?,
    ShieldColor: Fusion.UsedAs<Color3>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HideIcons: Fusion.UsedAs<boolean>?,
    HidePreviewIcon: Fusion.UsedAs<boolean>?,

    TextSize: number?,
    BarHeight: number?,
    IconHeight: number?,
    ShieldIconHeight: number?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(800, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    HealthColor = Colors.DeepRed,
    ShieldColor = Colors.ShieldBlue,
    OverhealthColor = Colors.Yellow,
    CornerRadius = UDim.new(1, 0),
    Padding = UDim.new(0, 6),

    TextSize = 22,
    BarHeight = 12,
    IconHeight = 48,
    ShieldIconHeight = 64,

    [Keys.TooltipPosition] = Vector2.new(0.5, 1)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local enemyStates = props.EnemyStates
    local healthThresholds = enemyStates.Thresholds

    local maxOverhealth = enemyStates.MaxOverhealth or enemyStates.Overhealth
    local hasOverhealth = scope:IsGreaterThan(enemyStates.Overhealth, 0)
    local hasDecayedHealth = scope:IsGreaterThan(enemyStates.DecayedHealth, 0)

    local healthProgress = scope:Computed(function(use, scope: typeof(scope))
        local health = use(enemyStates.Health) or 0
        local maxHealth = use(enemyStates.MaxHealth) or 1
        return math.clamp(health / maxHealth, 0, 1)
    end)

    local healthText = scope:Computed(function(use, scope: typeof(scope))
        local health = use(enemyStates.Health) or 0
        local maxHealth = use(enemyStates.MaxHealth) or 1
        local overhealth = use(enemyStates.Overhealth) or 0
        local output = ""

        if health then
            output = Utils.convertNumber(health)

            if maxHealth then
                output ..= `/{Utils.convertNumber(maxHealth)}`
            end
        end
        if overhealth > 0 then
            output = Utils.color(`{Utils.convertNumber(overhealth)} + `, props.OverhealthColor) .. output
        end

        local percentage = math.round(math.clamp(health / maxHealth * 100, 0, 100))
        output ..= Utils.transparency(` ({percentage}%)`, 0.25)
        return output
    end)

    -- Tooltips use the spawned enemy's identity rather than the shared model index.
    local assetEnemyStates = scope:EnemyProcessor({
        Asset = enemyStates.ModelName
    })
    local tooltipTypeKey = scope:Computed(function(use)
        local enemyType = use(enemyStates.EnemyType)
        if type(enemyType) == "string" and enemyType ~= "" then
            return Dependencies.Information.Enemies:GetEnemyTypeKey(enemyType)
        end
        return use(assetEnemyStates.TypeKey)
    end)
    local tooltipRarity = scope:Computed(function(use)
        local enemyType = use(enemyStates.EnemyType)
        if type(enemyType) == "string" and enemyType ~= "" then
            return Dependencies.Information.Enemies:GetRarity(enemyType)
        end
        return use(assetEnemyStates.Rarity)
    end)
    local tooltipEnemyStates = Utils.merge(assetEnemyStates, {
        DisplayName = scope:Fallback(enemyStates.DisplayName, assetEnemyStates.DisplayName),
        TypeKey = tooltipTypeKey,
        Gradient = scope:Switch(tooltipRarity)(Colors.Gradients, assetEnemyStates.Gradient),
        IndexChance = scope:Computed(function(use)
            return Dependencies.Information.Enemies:GetIndexChance(use(tooltipTypeKey))
        end)
    })

    local function enemyTooltip(tooltipScope: Fusion.Scope)
        local tooltipScope = innerScope(tooltipScope, Fusion, State, Components)
        return tooltipScope:EnemyTooltip({
            EnemyStates = tooltipEnemyStates
        })
    end

    return scope:Block(Utils.merge(
        props,
        {
            [Children] = {
                props[Children],

                Main = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = props.HorizontalAlignment,
                    Padding = props.Padding,

                    [Keys.TooltipPosition] = props[Keys.TooltipPosition],
                    [Keys.Tooltip] = scope:Fallback(props[Keys.Tooltip], enemyTooltip),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingBottom = UDim.new(0, 4)
                        },
                        Text = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 16),

                            [Children] = {
                                Name = scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    TextSize = props.TextSize,
                                    Text = enemyStates.Name,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    TextTruncate = Enum.TextTruncate.SplitWord,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                Health = scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    TextSize = props.TextSize,
                                    Text = healthText,
                                    TextXAlignment = Enum.TextXAlignment.Right,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                    LayoutOrder = 10
                                })
                            }
                        }),
                        Bar = scope:StyledBlock({
                            Size = UDim2.new(1, 0, 0, props.BarHeight),
                            AutomaticSize = Enum.AutomaticSize.None,
                            LayoutOrder = 5,

                            Content = scope:New "CanvasGroup" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    Health = scope:CanvasHealthBar({
                                        Value = healthProgress,
                                        BackgroundColor3 = props.HealthColor
                                    }),
                                    DecayedHealth = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasDecayedHealth) then
                                            return
                                        end

                                        local decayedHealthProgress = scope:Computed(function(use, scope: typeof(scope))
                                            local decayedHealth = use(enemyStates.DecayedHealth) or 0
                                            local maxHealth = use(enemyStates.MaxHealth) or 1

                                            local progress = math.clamp(decayedHealth / maxHealth, 0, 1)
                                            return math.isfinite(progress) and progress or 1
                                        end)

                                        return scope:DecayedHealthBar({
                                            HealthValue = healthProgress,
                                            DecayValue = decayedHealthProgress,
                                            ZIndex = 5,

                                            [Keys.TooltipPosition] = props[Keys.TooltipPosition]
                                        })
                                    end),
                                    Overhealth = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasOverhealth) then
                                            return
                                        end

                                        local overhealthTransparency = scope:Spring(scope:Value(0), 10)
                                        local overhealthProgress = scope:Computed(function(use, scope: typeof(scope))
                                            local overhealth = use(enemyStates.Overhealth) or 0
                                            local maxOverhealth = use(maxOverhealth) or 1
                                            return math.clamp(overhealth / maxOverhealth, 0, 1)
                                        end)

                                        -- If health changed while enemy has overhealth,
                                        -- temporarily hide overhealth to show health
                                        -- change.
                                        scope:Observer(enemyStates.Health):onChange(function()
                                            local overhealth = peek(enemyStates.Overhealth) or 0
                                            if overhealth > 0 then
                                                overhealthTransparency:setPosition(4)
                                            end
                                        end)

                                        return scope:CanvasHealthBar({
                                            Value = overhealthProgress,
                                            BackgroundColor3 = props.OverhealthColor,
                                            BackgroundTransparency = overhealthTransparency,
                                            ZIndex = 5
                                        })
                                    end)
                                }
                            },
                            Styling = {
                                scope:Stroke({
                                    Thickness = 3,
                                    CornerRadius = props.CornerRadius
                                })
                            },
                            Overlay = {
                                scope:ShieldBar({
                                    Shield = enemyStates.Shield,
                                    ShieldColor = props.ShieldColor,
                                    ZIndex = -50
                                }),
                                Divisions = scope:New "Folder" {
                                    [Children] = {
                                        scope:New "UIListLayout" {
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            HorizontalFlex = Enum.UIFlexAlignment.SpaceEvenly,
                                            VerticalFlex = Enum.UIFlexAlignment.SpaceEvenly
                                        },
                                        scope:ForPairs(
                                            table.create(4, true),
                                            function(use, scope: typeof(scope), index: number)
                                                return index,
                                                    scope:New "Frame" {
                                                        Size = UDim2.new(0, 3, 1, 0),
                                                        BackgroundColor3 = Color3.new(),
                                                        BackgroundTransparency = 0.5,
                                                        ZIndex = -10
                                                    }
                                            end
                                        )
                                    }
                                },
                                Shadow = scope:New "Frame" {
                                    Size = UDim2.new(1, -4, 1, -4),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundColor3 = Colors.Black,
                                    BackgroundTransparency = 0.8,
                                    ZIndex = -10,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                },

                                HealthThresholds = scope:ForPairs(
                                    scope:StableKeys(healthThresholds),
                                    function(use, scope: typeof(scope), index: number)
                                        local threshold = scope:KeyOf(healthThresholds, index)
                                        local isHidden = scope:IsLessThan(threshold, healthProgress)

                                        return index,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                if use(isHidden) then
                                                    return
                                                end

                                                return scope:ThresholdIcon({
                                                    Threshold = threshold
                                                })
                                            end)
                                    end
                                )
                            }
                        })
                    },
                    Overlay = {
                        LeftContent = scope:Block({
                            Position = UDim2.new(0, -4, 0.5, 0),
                            AnchorPoint = Vector2.new(1, 0.5),
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 4),

                            [Children] = {
                                Shield = scope:ShieldIcon({
                                    Size = UDim2.fromOffset(props.ShieldIconHeight, props.ShieldIconHeight),
                                    Shield = enemyStates.Shield,
                                    Detailed = true,
                                    LayoutOrder = -10
                                }),
                                EnemyIcon = scope:Computed(function(use, scope: typeof(scope))
                                    if use(props.HideIcons) or use(props.HidePreviewIcon) then
                                        return
                                    end

                                    return {
                                        scope:New "UIPadding" {
                                            PaddingRight = UDim.new(0, 12)
                                        },
                                        Icon = scope:BlackBlock({
                                            Size = UDim2.fromOffset(56, 56),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            CornerRadius = UDim.new(1, 0),

                                            Content = scope:AssetIcon({
                                                Size = UDim2.fromScale(1 / 1.6, 1 / 1.6),
                                                Asset = enemyStates.ModelName,
                                                FitModelScale = 1,
                                                CornerRadius = UDim.new(1, 0),
                                                HasShadow = false,
                                                HasTooltip = true,
                                                [Keys.Tooltip] = enemyTooltip
                                            }),
                                            Styling = {
                                                scope:Frame({
                                                    Size = UDim2.fromScale(1, 1),
                                                    BackgroundTransparency = 0.25,

                                                    [Children] = {
                                                        scope:New "UICorner" {
                                                            CornerRadius = UDim.new(1, 0)
                                                        },
                                                        scope:New "UIGradient" {
                                                            Color = Colors.Gradients.BrightRed,
                                                            Transparency = NumberSequence.new(1, 0),
                                                            Rotation = 90
                                                        }
                                                    }
                                                }),
                                                scope:Frame({
                                                    Size = UDim2.fromScale(1, 1),
                                                    BackgroundTransparency = 0.25,

                                                    [Children] = {
                                                        scope:New "UICorner" {
                                                            CornerRadius = UDim.new(1, 0)
                                                        },
                                                        scope:GradientShine({
                                                            Color = Colors.Gradients.BrightRed,
                                                            Speed = 0.5,
                                                            Interval = 1,
                                                            Rotation = -90
                                                        })
                                                    }
                                                })
                                            },
                                            Overlay = {
                                                scope:Icon_26px({
                                                    Position = UDim2.fromScale(0.5, 0),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Icon = Images.Icons_26px.Crown,
                                                    ImageGradient = Colors.Gradients.BrightRed,
                                                    ZIndex = 10
                                                }),
                                                scope:Stroke({
                                                    Thickness = 4,
                                                    Color = Colors.White,
                                                    CornerRadius = UDim.new(1, 0),

                                                    [Children] = scope:New "UIGradient" {
                                                        Color = Colors.Gradients.BrightRed,
                                                        Rotation = 45
                                                    }
                                                }),
                                                scope:Stroke({
                                                    Thickness = 2,
                                                    Inset = -4,
                                                    Color = Colors.Black,
                                                    CornerRadius = UDim.new(1, 0)
                                                })
                                            }
                                        })
                                    }
                                end)
                            }
                        })
                    }
                }),
                Icons = scope:Computed(function(use, scope: typeof(scope))
                    if not use(props.HideIcons) then
                        return scope:Block({
                            Size = UDim2.new(1, 0, 0, 48),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = props.HorizontalAlignment,
                            Wraps = true,
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 4)
                                },
                                scope:Resistances({
                                    Resistances = enemyStates.Resistances,

                                    [Keys.TooltipPosition] = Vector2.new(0.5, 1)
                                }),
                                scope:Modifiers({
                                    Modifiers = enemyStates.Modifiers,
                                    DisabledModifiers = enemyStates.DisabledModifiers,
                                    LayoutOrder = 10,

                                    [Keys.TooltipPosition] = Vector2.new(0.5, 1)
                                }),
                                scope:StatusEffects({
                                    StatusEffects = enemyStates.StatusEffects,
                                    StatusEffectStacks = enemyStates.StatusEffectStacks,
                                    LayoutOrder = 20,

                                    [Keys.TooltipPosition] = Vector2.new(0.5, 1)
                                })
                            }
                        })
                    end
                end)
            }
        } :: Properties
    ))
end
