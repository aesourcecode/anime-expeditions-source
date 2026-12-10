local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Player: Fusion.UsedAs<Player>?,
    Detailed: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 8),
    Offset = 3,
    MaxDistance = 50,
    LabelGradient = Colors.Gradients.SolidWhite
}

local function decodeHTMLEscapes(text: string)
    local replacements = {
        ["&lt;"] = "<",
        ["&gt;"] = ">",
        ["&quot;"] = '"',
        ["&apos;"] = "'",
        ["&amp;"] = "&"
    }

    local decodedText = string.gsub(text, "(&[^;]+;)", function(match)
        return replacements[match] or match
    end)
    return decodedText
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local chatMessages = scope:Fallback(scope:KeyOf(Dependencies.PlayerChatMessages, props.Player), {})

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:ForValues(chatMessages, function(use, scope: typeof(scope), message: TextChatMessage)
                local intro = scope:Intro(20)
                local outro = scope:Intro(20, nil, 5)
                local alpha = scope:Lerp(intro, 0, outro)
                local transparency = scope:Lerp(1, 0, alpha)

                local rawText = scope:PropertyOf(message, "Text")
                local text = scope:Output(decodeHTMLEscapes, rawText)

                return scope:StyledBlock({
                    Size = UDim2.fromScale(),
                    AutomaticSize = Enum.AutomaticSize.XY,
                    LayoutOrder = message.Timestamp.UnixTimestamp,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12),
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8)
                        },
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = text,
                            TextSize = 18,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            TextWrapped = true,
                            TextColor3 = Colors.Black,
                            TextTransparency = transparency,
                            StrokeThickness = 0,
                            StrokeTransparency = 1,
                            RichText = false,
                            FontFace = Font.fromEnum(Enum.Font.BuilderSans),

                            [Children] = scope:New "UISizeConstraint" {
                                MaxSize = Vector2.new(480, math.huge)
                            }
                        })
                    },
                    Styling = scope:New "Frame" {
                        Size = scope:Lerp(UDim2.new(1, -24, 1, -8), UDim2.fromScale(1, 1), alpha),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = transparency,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = UDim.new(0, 12)
                        }
                    }
                })
            end)
        }
    }))
end
