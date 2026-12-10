local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Nodes = require(ReplicatedStorage.Nodes)

local MenuButton = require(script.Parent.Default)
local Components = {
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    GuildProcessor = require(Package.Components.Processors.Guild),
    DefaultButton = require(script.Parent.Default)
}

export type Properties = MenuButton.Properties
local DefaultProperties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local isInGuild = scope:IsValid(Dependencies.GuildData, "table")
    local guildStates = scope:GuildProcessor({
        GuildData = Dependencies.GuildData
    })

    -- Styling
    local button = scope:Value()
    local _buttonStates = scope:ButtonStates(button)
    local gradient = scope:Switch(isInGuild)({
        Default = Colors.Gradients.Guild,
        [true] = guildStates.Gradient
    })
    local iconGradient = scope:Switch(isInGuild)({
        Default = Colors.Gradients.SolidWhite,
        [true] = guildStates.BrightGradient
    })
    local icon = scope:Switch(isInGuild)({
        Default = Images.MenuIcons.Guild,
        [true] = Images.MenuIcons.GuildColorless
    })
    local iconShine = scope:Switch(isInGuild)({
        Default = Images.HighlightedMenuIcons.Guild,
        [true] = Images.HighlightedMenuIcons.GuildColorless
    })

    local originalOnActivated = props.OnActivated
    local function onActivated(...)
        if Dependencies.Information.GuildDisabled then
            Nodes.CLIENT_WARN:FireSelf("Guilds are temporarily disabled!")
            return
        end

        if originalOnActivated then
            originalOnActivated(...)
        end
    end

    return button:set(scope:DefaultButton(Utils.merge(props, {
        Icon = icon,
        IconShine = iconShine,
        IconGradient = iconGradient,
        Gradient = gradient,
        OnActivated = onActivated,
        Label = scope:Switch(isInGuild)({
            [true] = ""
        }),

        ColorIcon = true,

        Labels = {
            GuildName = scope:Computed(function(use, scope: typeof(scope))
                if use(isInGuild) then
                    return scope:StyledTextLabel({
                        Size = UDim2.fromScale(1.1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = guildStates.Name,
                        TextSize = 22,
                        TextGradient = scope:Output(Utils.overlay, guildStates.Gradient, Colors.White, 0.5),
                        StrokeColor = guildStates.StrokeColor,
                        GlowGradient = guildStates.GlowGradient,
                        RichText = false,
                        GradientRotation = 90,
                        TextWrapped = true,
                        LayoutOrder = 110
                    })
                end
            end)
        }
    })))
end
