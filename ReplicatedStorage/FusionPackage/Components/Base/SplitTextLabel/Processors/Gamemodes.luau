local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local input = {}
    for gamemode, gamemodeInfo in Dependencies.Information.Gamemodes do
        input[`${gamemode}`] = gamemode
        input[`$Gamemode_{gamemode}`] = gamemode
    end

    return scope:ForPairs(input, function(use, scope: typeof(scope), textInput: string, gamemode: string)
        return textInput,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                local gamemodeStates = scope:GamemodeProcessor({
                    Gamemode = gamemode
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(gamemodeStates.DisplayName) or gamemode
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = gamemodeStates.Gradient,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [Keys.Tooltip] = function(scope: typeof(scope))
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    return scope:BaseTooltip({
                                        Title = gamemodeStates.DisplayName,
                                        Subtitle = scope:Output(string.format, "%s Gamemode", gamemodeStates.Label),
                                        SubtitleGradient = gamemodeStates.Gradient,
                                        SubtitleGradientRotation = 90,
                                        Gradient = gamemodeStates.Gradient
                                    })
                                end,

                                [OnEvent("Activated")] = function()
                                    local gamemode = peek(gamemode)
                                    Actions.ViewGamemode(gamemode)
                                    Actions.CloseObtainments()
                                end
                            })
                        })
                    })
                }
            end
    end)
end
