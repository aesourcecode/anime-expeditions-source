-- Winter gamemode: world billboard for a frozen captive or the Expedition Captain's ice,
-- drawn by Game.EnemyHealth. Sizes follow Base.Bar.EnemyHealth. The bar art is a fixed
-- 10:1 image, so bigger entities scale the whole billboard (HealthBarScale). Labels use
-- AttackWarning's black card with a tinted inset stroke, centred under the bar.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    HealthBar = require(Package.Components.Base.Bar.ImageHealthBar),
    HealthBarBackground = require(Package.Components.Base.Bar.ImageHealthBar.Background)
}

export type Bonus = {
    Stat: string?,
    Text: string
}
export type Properties = {
    Name: Fusion.UsedAs<string>,
    Health: Fusion.UsedAs<number>,
    MaxHealth: Fusion.UsedAs<number>,
    Bonus: Fusion.UsedAs<Bonus?>?,
    Freed: Fusion.UsedAs<boolean>?,
    Captain: Fusion.UsedAs<boolean>?,
    Wave: Fusion.UsedAs<number>?,
    ReleaseWave: Fusion.UsedAs<number>?,
    Animated: Fusion.UsedAs<boolean>?,
    [any]: any
}

type Segment = {
    Text: string?,
    Icon: string?,
    Role: "Value" | "Word" | "Status" | "Icon" | "Spacer",
    Gradient: ColorSequence?,
    Transparency: number?
}
type Label = {
    Icon: string?,
    IconGradient: ColorSequence?,
    Segments: { Segment },
    Tone: "Ice" | "Freed" | "Warn" | "Quiet",
    Headline: boolean?,
    Pulse: boolean?,
    LayoutOrder: number?
}

local Parameters = {
    IceGradient = Colors.Gradients.TrainingGrounds,
    FreedGradient = Colors.Gradients.Green,
    -- Orange (Colors.Gradients.Orange's light stop) into Colors.Red, so the thaw warning
    -- reads hot and urgent
    WarnGradient = ColorSequence.new(Color3.fromRGB(255, 163, 82), Colors.Red),
    ToneColors = {
        Ice = Color3.fromRGB(49, 151, 255),
        Freed = Colors.Green,
        Warn = Colors.Red,
        Quiet = Colors.White
    },

    BarSize = Vector2.new(240, 24),
    RowGap = 4,
    ColumnGap = 6,
    EdgePadding = 8,

    NameTextSize = 28,
    NameHeight = 24,
    BarTextSize = 20,
    BarFont = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
    CrownSize = 28,
    NearFreedProgress = 0.2,

    -- Card: AttackWarning (Black theme at 0.18, black stroke 0.3, tinted inset stroke 2
    -- at 0.65, radius 8)
    Card = {
        IconSize = 22,
        ValueTextSize = 24,
        WordTextSize = 20,
        Gap = 6,
        PaddingX = 10,
        PaddingY = 6,
        CornerRadius = UDim.new(0, 8),
        ToneStrokeTransparency = 0.65,
        UrgentStrokeTransparency = 0.3,
        Fonts = {
            Value = Font.fromName("FredokaOne"),
            Status = Font.fromName("FredokaOne"),
            Word = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
        }
    }
}

local function statGradient(stat: string?): ColorSequence?
    if not stat then
        return nil
    end
    -- Same recipe as Processors.GameUnit.GameUnitBuffs StatGradient
    local color = Constants.StatColors[stat] or Colors.White
    return ColorSequence.new(Utils.overlay(color, Colors.White, 0.5), Utils.overlay(color, Colors.Black, 0.5))
end

local function nameLabel(scope: any, text: string, layoutOrder: number?)
    return scope:StyledTextLabel({
        Size = UDim2.fromOffset(0, Parameters.NameHeight),
        AutomaticSize = Enum.AutomaticSize.X,
        TextSize = Parameters.NameTextSize,
        Text = text,
        RichText = false,
        LayoutOrder = layoutOrder
    })
end

local function pulseScale(scope: any, animated: boolean, pulse: boolean?)
    if not (animated and pulse) then
        return nil
    end
    local osClock = scope:OsClock()
    return scope:New "UIScale" {
        Scale = scope:Computed(function(use)
            return 1 + 0.04 * math.sin(use(osClock) * math.pi * 2.4)
        end)
    }
end

local function popScale(scope: any, animated: boolean)
    if not animated then
        return nil
    end
    local scale = scope:Spring(scope:Value(1), 22, 0.45)
    scale:setPosition(1.35)
    return scope:New "UIScale" {
        Scale = scale
    }
end

local function segmentLabel(scope: any, segment: Segment, layoutOrder: number)
    if segment.Role == "Spacer" then
        return scope:New "Frame" {
            Size = UDim2.fromOffset(6, 0),
            BackgroundTransparency = 1,
            LayoutOrder = layoutOrder
        }
    elseif segment.Role == "Icon" then
        local iconSize = Parameters.Card.IconSize
        return scope:Icon_26px({
            Size = UDim2.fromOffset(iconSize, iconSize),
            Icon = segment.Icon,
            ImageGradient = segment.Gradient,
            LayoutOrder = layoutOrder
        })
    end
    local textSize = if segment.Role == "Word" then Parameters.Card.WordTextSize else Parameters.Card.ValueTextSize
    return scope:StyledTextLabel({
        Size = UDim2.fromOffset(0, textSize),
        AutomaticSize = Enum.AutomaticSize.X,
        TextSize = textSize,
        Text = segment.Text,
        TextTransparency = segment.Transparency,
        TextGradient = segment.Gradient,
        FontFace = Parameters.Card.Fonts[segment.Role],
        RichText = false,
        LayoutOrder = layoutOrder
    })
end

local function segmentLabels(scope: any, label: Label)
    local output = {}
    for index, segment in label.Segments do
        output[index] = segmentLabel(scope, segment, index)
    end
    return output
end

-- AttackWarning card: Black theme, tinted inset stroke, icon then text segments
local function cardLabel(scope: any, label: Label, animated: boolean)
    local style = Parameters.Card
    local isUrgent = label.Tone == "Warn" or label.Pulse == true

    return scope:ThemedBlock({
        Name = "CardLabel",
        Size = UDim2.fromOffset(0, style.ValueTextSize + style.PaddingY * 2),
        AutomaticSize = Enum.AutomaticSize.X,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, style.Gap),
        Theme = "Black",
        CornerRadius = style.CornerRadius,
        BackgroundTransparency = 0.18,
        StrokeTransparency = 0.3,
        Interactable = false,
        LayoutOrder = label.LayoutOrder,

        [Children] = {
            pulseScale(scope, animated, label.Pulse),
            if label.Headline then popScale(scope, animated) else nil
        },
        Styling = scope:Stroke({
            Thickness = 2,
            Inset = 1,
            CornerRadius = style.CornerRadius,
            Color = Parameters.ToneColors[label.Tone],
            Transparency = if isUrgent then style.UrgentStrokeTransparency else style.ToneStrokeTransparency,
            ZIndex = -90
        }),
        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, style.PaddingX),
                PaddingRight = UDim.new(0, style.PaddingX),
                PaddingTop = UDim.new(0, style.PaddingY),
                PaddingBottom = UDim.new(0, style.PaddingY)
            },
            Icon = label.Icon and scope:Icon_26px({
                Size = UDim2.fromOffset(style.IconSize, style.IconSize),
                Icon = label.Icon,
                ImageGradient = label.IconGradient
            }),
            Text = segmentLabels(scope, label)
        }
    })
end

local function healthBar(scope: any, size: Vector2, progress: any, text: any, layoutOrder: number?)
    return scope:HealthBarBackground({
        Size = UDim2.fromOffset(size.X, size.Y),
        Value = progress,
        LayoutOrder = layoutOrder,

        [Children] = {
            Health = scope:HealthBar({
                Size = UDim2.fromScale(1, 1),
                Value = progress,
                ImageColor3 = Colors.White,
                ImageGradient = Parameters.IceGradient,
                GradientRotation = 90,
                ZIndex = -10
            }),
            Text = scope:StyledTextLabel({
                Size = UDim2.new(1, 0, 0, Parameters.BarTextSize),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                TextSize = Parameters.BarTextSize,
                Text = text,
                FontFace = Parameters.BarFont,
                ZIndex = 10
            })
        }
    })
end

local function row(scope: any, layoutOrder: number, children: { [any]: any })
    return scope:Block({
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, Parameters.ColumnGap),
        LayoutOrder = layoutOrder,

        [Children] = children
    })
end

-- Bonuses without a stat (Subtitle fallback) show text only
local function bonusIcon(bonus: Bonus): string?
    if not bonus.Stat then
        return nil
    end
    return Constants.StatIcons[bonus.Stat] or Images.StatIcons.Damage
end

local function bonusSegments(bonus: Bonus, gradient: ColorSequence): { Segment }
    local value, word = string.match(bonus.Text, "^(%S+)%s+(.+)$")
    if not value then
        return { { Text = bonus.Text, Role = "Value", Gradient = gradient } }
    end
    return {
        { Text = value, Role = "Value", Gradient = gradient },
        { Text = word, Role = "Word" }
    }
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local progress = scope:Computed(function(use)
        local health = use(props.Health) or 0
        local maxHealth = use(props.MaxHealth) or 1
        local value = math.clamp(health / maxHealth, 0, 1)
        return if math.isfinite(value) then value else 1
    end)
    local healthText = scope:Computed(function(use)
        local health = math.max(use(props.Health) or 0, 0)
        return `{Utils.convertNumber(health)}/{Utils.convertNumber(use(props.MaxHealth) or 0)}`
    end)
    local captainHealthText = scope:Computed(function(use)
        local percentage = math.round(use(progress) * 100)
        return use(healthText) .. Utils.transparency(` ({percentage}%)`, 0.25)
    end)
    local isNearFreed = scope:Computed(function(use)
        local value = use(progress)
        return value > 0 and value <= Parameters.NearFreedProgress
    end)

    return scope:Block({
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder,
        Parent = props.Parent,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, Parameters.RowGap),

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, Parameters.EdgePadding),
                PaddingBottom = UDim.new(0, Parameters.EdgePadding),
                PaddingLeft = UDim.new(0, Parameters.EdgePadding),
                PaddingRight = UDim.new(0, Parameters.EdgePadding)
            },
            Content = scope:Computed(function(use, scope: typeof(scope))
                local name = use(props.Name) or ""
                local isFreed = use(props.Freed) == true
                local animated = use(props.Animated) ~= false

                if use(props.Captain) then
                    if isFreed then
                        return {
                            Name = nameLabel(scope, name),
                            Status = cardLabel(scope, {
                                Icon = Images.Icons_26px.Warning,
                                IconGradient = Parameters.WarnGradient,
                                Segments = {
                                    { Text = "Thawed!", Role = "Status", Gradient = Parameters.WarnGradient }
                                },
                                Tone = "Warn",
                                Headline = true,
                                LayoutOrder = 1
                            }, animated)
                        }
                    end

                    local releaseWave = use(props.ReleaseWave) or 20
                    -- Wave is 0 before the first wave starts
                    local wavesLeft = releaseWave + 1 - math.max(use(props.Wave) or 1, 1)
                    local isThawing = wavesLeft <= 1
                    local thaw: Label = if isThawing
                        then {
                            Icon = Images.Icons_26px.Warning,
                            IconGradient = Parameters.WarnGradient,
                            Segments = {
                                { Text = "Thaws Next Wave!", Role = "Status", Gradient = Parameters.WarnGradient }
                            },
                            Tone = "Warn",
                            Pulse = true,
                            LayoutOrder = 2
                        }
                        else {
                            Icon = Images.Icons_26px.Clock,
                            Segments = { { Text = `Thaws in {wavesLeft} Waves`, Role = "Word", Transparency = 0.25 } },
                            Tone = "Quiet",
                            LayoutOrder = 2
                        }

                    return {
                        Header = row(scope, 0, {
                            Crown = scope:Icon_26px({
                                Size = UDim2.fromOffset(Parameters.CrownSize, Parameters.CrownSize),
                                Icon = Images.Icons_26px.Crown
                            }),
                            Name = nameLabel(scope, name, 1)
                        }),
                        Bar = healthBar(scope, Parameters.BarSize, progress, captainHealthText, 1),
                        Thaw = cardLabel(scope, thaw, animated)
                    }
                end

                local bonus = use(props.Bonus)

                if isFreed then
                    -- One card: "Freed!" then the bonus it unlocked
                    local segments: { Segment } =
                        { { Text = "Freed!", Role = "Status", Gradient = Parameters.FreedGradient } }
                    if bonus then
                        table.insert(segments, { Role = "Spacer" })
                        local icon = bonusIcon(bonus)
                        if icon then
                            table.insert(segments, { Role = "Icon", Icon = icon, Gradient = statGradient(bonus.Stat) })
                        end
                        for _, segment in bonusSegments(bonus, Parameters.FreedGradient) do
                            table.insert(segments, segment)
                        end
                    end
                    return {
                        Name = nameLabel(scope, (string.gsub(name, "^Frozen ", ""))),
                        Status = cardLabel(scope, {
                            Icon = Images.Icons_26px.Check,
                            IconGradient = Parameters.FreedGradient,
                            Segments = segments,
                            Tone = "Freed",
                            Headline = true,
                            LayoutOrder = 1
                        }, animated)
                    }
                end

                return {
                    Name = nameLabel(scope, name),
                    Bar = healthBar(scope, Parameters.BarSize, progress, healthText, 1),
                    Bonus = bonus and cardLabel(scope, {
                        Icon = bonusIcon(bonus),
                        IconGradient = statGradient(bonus.Stat),
                        Segments = bonusSegments(bonus, Parameters.IceGradient),
                        Tone = "Ice",
                        Pulse = use(isNearFreed),
                        LayoutOrder = 2
                    }, animated)
                }
            end)
        }
    })
end
