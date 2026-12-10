local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    HealthBar = require(Package.Components.Base.Bar.ImageHealthBar),
    DecayedHealthBar = require(Package.Components.Base.Bar.ImageHealthBar.Decayed),
    HealthBarBackground = require(Package.Components.Base.Bar.ImageHealthBar.Background),
    StatusEffects = require(script.StatusEffects),
    ShieldIcon = require(script.ShieldIcon),
    Modifiers = require(script.Modifiers),
    Resistances = require(script.Resistances),
    DisplayedAssets = require(script.DisplayedAssets)
}
type Properties = {
    -- Optional preprojected fields; the caller owns them in a compatible scope.
    EnemyStates: { [string]: Fusion.UsedAs<any> },
    HealthColor: Fusion.UsedAs<Color3>?,
    Detailed: Fusion.UsedAs<boolean>,
    DisplayTags: Fusion.UsedAs<boolean>,
    DisplayStatusEffects: Fusion.UsedAs<boolean>,
    StableStatusEffects: boolean?,
    LayerParents: {
        Labels: Instance?,
        Status: Instance?,
        Tags: Instance?
    }?,
    [any]: any
}
local Parameters = {
    Image = "rbxassetid://103680021546783",
    OffsetSize = Vector2.new(960, 96),

    HealthColor = Colors.DeepRed,
    ShieldColor = Colors.ShieldBlue,
    DecayedHealthColor = Colors.DeepGreen,
    OverhealthColor = Colors.Yellow,
    SubtitleColor = Colors.IndicatorBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local layerParents = props.LayerParents

    local function routeLayer(contentScope: Fusion.Scope, layer: string, content: Fusion.Child): Fusion.Child
        local parent = layerParents and layerParents[layer]
        if not parent then
            return content
        end

        -- Each layer uses the health bar's local coordinates, including its out-of-bounds
        -- labels and icons. Its canvas is owned by the caller.
        contentScope:New "Frame" {
            Name = "EnemyHealth" .. layer,
            Size = props.Size or UDim2.fromOffset(240, 24),
            Position = props.Position,
            AnchorPoint = props.AnchorPoint,
            BackgroundTransparency = 1,
            ZIndex = props.ZIndex,
            Parent = parent,

            [Children] = content
        }
        return nil
    end

    local enemyStates = props.EnemyStates
    local maxOverhealth = enemyStates.MaxOverhealth or enemyStates.Overhealth
    local hasOverhealth = scope:IsGreaterThan(enemyStates.Overhealth, 0)
    local hasDecayedHealth = scope:IsGreaterThan(enemyStates.DecayedHealth, 0)

    local healthProgress = scope:Computed(function(use, scope: typeof(scope))
        local health = use(enemyStates.Health) or 0
        local maxHealth = use(enemyStates.MaxHealth) or 1

        local progress = math.clamp(health / maxHealth, 0, 1)
        return math.isfinite(progress) and progress or 1
    end)

    local healthColor = scope:Computed(function(use, scope: typeof(scope))
        local shield = use(enemyStates.Shield) or 0
        if shield > 0 then
            return Parameters.ShieldColor
        end
        return use(scope:Fallback(props.HealthColor, Parameters.HealthColor))
    end)

    local healthText = scope:Computed(function(use, scope: typeof(scope))
        local health = use(enemyStates.Health)
        local maxHealth = use(enemyStates.MaxHealth)
        local overhealth = use(enemyStates.Overhealth) or 0
        local output = ""

        if health then
            output = Utils.convertNumber(health)

            if maxHealth then
                output ..= `/{Utils.convertNumber(maxHealth)}`
            end
        end
        if overhealth > 0 then
            output = Utils.color(`{Utils.convertNumber(overhealth)} + `, Parameters.OverhealthColor) .. output
        end

        local subtitle = use(enemyStates.Subtitle)
        if subtitle then
            output ..= Utils.color(`  {subtitle}`, Parameters.SubtitleColor)
        end
        return output
    end)

    return scope:HealthBarBackground(Utils.merge(props, {
        Value = healthProgress,

        [Children] = {
            props[Children],

            Detailed = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Detailed) then
                    return {
                        Health = scope:StyledTextLabel({
                            Size = UDim2.new(1, 0, 0, 20),
                            Position = UDim2.fromScale(0, 0.5),
                            AnchorPoint = Vector2.new(0, 0.5),
                            TextSize = 20,
                            Text = healthText,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            -- RichText = false,
                            ZIndex = 10
                        }),
                        Name = routeLayer(
                            scope,
                            "Labels",
                            scope:StyledTextLabel({
                                Size = UDim2.new(1, 0, 0, 24),
                                Position = UDim2.fromOffset(0, -4),
                                AnchorPoint = Vector2.yAxis,
                                TextSize = 28,
                                Text = enemyStates.Name,
                                RichText = false,
                                ZIndex = 10
                            })
                        ),
                        StatusEffects = scope:Computed(function(use, scope: typeof(scope))
                            if not use(props.DisplayStatusEffects) then
                                return
                            end

                            return routeLayer(
                                scope,
                                "Status",
                                scope:Block({
                                    Size = UDim2.new(1, 0, 0, 48),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Position = UDim2.new(0.5, 0, 1, 8),
                                    AnchorPoint = Vector2.new(0.5, 0),
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                    [Children] = {
                                        scope:StatusEffects({
                                            StatusEffects = enemyStates.StatusEffects,
                                            StatusEffectStacks = enemyStates.StatusEffectStacks,
                                            StableIdentity = props.StableStatusEffects
                                        })
                                    }
                                })
                            )
                        end),
                        Modifiers = scope:Computed(function(use, scope: typeof(scope))
                            if not use(props.DisplayTags) then
                                return
                            end

                            return routeLayer(
                                scope,
                                "Tags",
                                scope:Block({
                                    Size = UDim2.new(1, 0, 0, 48),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Position = UDim2.new(0.5, 0, 0, -4 - 28 - 4),
                                    AnchorPoint = Vector2.new(0.5, 1),
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                    [Children] = {
                                        scope:Modifiers({
                                            Modifiers = enemyStates.Modifiers,
                                            DisabledModifiers = enemyStates.DisabledModifiers
                                        }),
                                        scope:Resistances({
                                            Resistances = enemyStates.Resistances,
                                            LayoutOrder = 100
                                        }),
                                        scope:DisplayedAssets({
                                            EnemyStates = enemyStates,
                                            LayoutOrder = 200
                                        })
                                    }
                                })
                            )
                        end)
                    }
                end
            end),

            Shield = scope:ShieldIcon({
                Shield = enemyStates.Shield,
                Detailed = props.Detailed
            }),

            Health = scope:HealthBar({
                Size = UDim2.fromScale(1, 1),
                Value = healthProgress,
                ImageColor3 = healthColor,
                ZIndex = -10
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
                    Size = UDim2.fromScale(1, 1),
                    HealthValue = healthProgress,
                    DecayValue = decayedHealthProgress,
                    ImageColor3 = props.DecayedHealthColor,
                    ZIndex = -9
                })
            end),
            Overhealth = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasOverhealth) then
                    return
                end

                local overhealthTransparency = scope:Spring(scope:Value(0.35), 10)
                local overhealthProgress = scope:Computed(function(use, scope: typeof(scope))
                    local overhealth = use(enemyStates.Overhealth) or 0
                    local maxOverhealth = use(maxOverhealth) or 1

                    local progress = math.clamp(overhealth / maxOverhealth, 0, 1)
                    return math.isfinite(progress) and progress or 1
                end)

                -- If health changed while enemy has overhealth, temporarily hide
                -- overhealth to show health change.
                scope:Observer(enemyStates.Health):onChange(function()
                    local overhealth = peek(enemyStates.Overhealth) or 0
                    if overhealth > 0 then
                        overhealthTransparency:setPosition(4)
                    end
                end)

                return scope:HealthBar({
                    Size = UDim2.fromScale(1, 1),
                    Value = overhealthProgress,
                    Detailed = props.Detailed,
                    ImageColor3 = Parameters.OverhealthColor,
                    ImageTransparency = overhealthTransparency,
                    ZIndex = -5
                })
            end)
        }
    }))
end
