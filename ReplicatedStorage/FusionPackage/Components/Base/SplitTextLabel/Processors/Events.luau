local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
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

    return scope:ForPairs(
        Dependencies.Information.Events,
        function(use, scope: typeof(scope), eventId: string, staticEventInfo)
            return `$Event_{eventId}`,
                function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                    local scope = innerScope(scope, Fusion, State, Components)

                    local eventInfo = scope:KeyOf(Shared.Events, eventId)
                    local displayName =
                        scope:Fallback(scope:KeyOf(eventInfo, "DisplayName"), staticEventInfo.DisplayName)
                    local gradient = scope:Fallback(scope:KeyOf(eventInfo, "Gradient"), staticEventInfo.Gradient)
                    local label = scope:Fallback(scope:KeyOf(eventInfo, "Label"), staticEventInfo.Label)

                    return {
                        GuiObject = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local name = use(displayName)
                                return Utils.weight(Utils.underline(name), "ExtraBold")
                            end),
                            TextGradient = gradient,
                            TextSize = textProps.TextSize,
                            FontFace = textProps.FontFace,

                            [Children] = scope:Sizeless({
                                [Children] = scope:ButtonBase({
                                    [Keys.Tooltip] = function(scope: typeof(scope))
                                        local scope = innerScope(scope, Fusion, State, Components)

                                        return scope:BaseTooltip({
                                            Title = displayName,
                                            Subtitle = scope:Fallback(label, "Event"),
                                            SubtitleGradient = gradient,
                                            SubtitleGradientRotation = 90,
                                            Gradient = gradient
                                        })
                                    end,

                                    [OnEvent("Activated")] = function()
                                        if not peek(eventInfo) then
                                            return
                                        end
                                        Actions.ViewEvent(eventId)
                                        Actions.CloseEventCalendar()
                                        Actions.CloseObtainments()
                                    end
                                })
                            })
                        })
                    }
                end
        end
    )
end
