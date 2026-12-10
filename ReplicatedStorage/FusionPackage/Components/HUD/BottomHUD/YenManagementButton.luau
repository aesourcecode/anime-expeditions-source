local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local DarkIconButton = require(Package.Components.Base.Button.DarkIcon)
local Components = {
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    HasCommandAccess = require(Package.Components.Processors.HasCommandAccess),
    AmountPrompt = require(Package.Components.Prompts.Amount)
}

type Properties = DarkIconButton.Properties
local DefaultProperties = {
    Size = UDim2.fromOffset(36, 36),
    Icon = Images.Icons_26px.Yen,

    [Keys.Tooltip] = "Set Yen",
    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local hasCommandAccess = scope:HasCommandAccess()
    local isYenManagementAllowed = scope:KeyOf(Dependencies.GameState, "Parameters", "Settings", "YenManagement")
    local isVisible = scope:Or(hasCommandAccess, isYenManagementAllowed)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(isVisible) then
            return
        end

        -- Functions
        local function promptYenManagement()
            local promptScope = scoped(Fusion, State, Components)
            local playerYen = promptScope:KeyOf(Dependencies.GamePlayerState, "Yen")
            local amount = promptScope:Value(peek(playerYen) or 0)

            scope:AmountPrompt({
                Value = amount,
                Min = 1,
                Max = Dependencies.Information.MaxYen,

                Title = "Set Yen",
                Gradient = Colors.Gradients.Yen,
                Icon = Images.Icons_26px.Yen,
                Text = `How much yen would you like to have?`,
                SubText = scope:Computed(function(use, scope: typeof(scope))
                    local amount = use(amount)
                    return `(New Amount: {Constants.Yen}{Utils.formatNumber(amount)})`
                end),
                PlaceholderText = `({1} - {Utils.formatNumber(Dependencies.Information.MaxYen)}})`,
                OnAccept = function()
                    Actions.Game_SetYen(peek(amount))
                end,
                OnCancel = function() end,
                OnClose = function()
                    promptScope:doCleanup()
                end
            })
        end

        return scope:DarkIconButton(Utils.merge(props, {
            [OnEvent("Activated")] = promptYenManagement
        }))
    end)
end
