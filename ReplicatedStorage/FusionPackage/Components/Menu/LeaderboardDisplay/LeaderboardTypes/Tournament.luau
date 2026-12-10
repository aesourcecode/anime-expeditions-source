local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    TournamentButton = require(Package.Components.Menu.Tournament.TournamentButton),
    TournamentLeaderboard = require(Package.Components.Menu.Tournament.Leaderboard),
    StatLabel = require(Package.Components.Menu.Tournament.StatLabel)
}
export type Properties = {
    Adornee: Fusion.UsedAs<Instance>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 12),

    Gradient = Colors.Gradients.Tournament
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local lockedId = scope:AttributeOf(props.Adornee, "TournamentId")
    local selectedId = scope:Value()
    local isTournamentSelected = scope:IsValid(selectedId)
    local isLocked = scope:IsValid(lockedId)

    scope:Observer(lockedId):onBind(function()
        selectedId:set(peek(lockedId))
    end)

    -- Styling
    local gradient = props.Gradient

    return scope:Block(Utils.merge(props, {
        BackgroundTransparency = 1,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            TournamentSelection = scope:Computed(function(use, scope: typeof(scope))
                if not use(isTournamentSelected) then
                    return {
                        Title = scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = "Tournaments",
                            TextSize = 28,
                            TextGradient = gradient,
                            GradientRotation = 90,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            LayoutOrder = -10
                        }),
                        scope:Computed(function(use, scope: typeof(scope))
                            local tournamentButtons = scope:ForPairs(Shared.OrderedTournaments, function(
                                use,
                                scope: typeof(scope),
                                index: number,
                                tournamentId: string
                            )
                                local isSelected = scope:IsEqual(selectedId, tournamentId)

                                return index,
                                    scope:TournamentButton({
                                        Size = UDim2.new(1, 0, 0, 132),
                                        TournamentId = tournamentId,
                                        Gradient = gradient,
                                        Selected = isSelected,
                                        LayoutOrder = index,
                                        ZIndex = -index,

                                        [OnEvent("Activated")] = function()
                                            selectedId:set(tournamentId)
                                        end
                                    })
                            end)

                            return scope:StyledScrollingFrame({
                                Size = UDim2.fromScale(1, 1),
                                Padding = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),

                                Content = tournamentButtons,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        end)
                    }
                end
            end),

            Leaderboard = scope:Computed(function(use, scope: typeof(scope))
                if use(isTournamentSelected) then
                    local tournamentStates = scope:TournamentProcessor({
                        TournamentId = selectedId
                    })

                    return {
                        Title = scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Output(string.format, "%s", tournamentStates.TournamentName),
                            TextSize = 28,
                            TextGradient = tournamentStates.Gradient,
                            GradientRotation = 90,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        }),
                        HeaderLabels = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 5,

                            [Children] = {
                                scope:ForPairs(
                                    { "DisplayTimeLeft", "BracketDisplay" },
                                    function(use, scope: typeof(scope), index: number, stat: string)
                                        return index,
                                            scope:StatLabel({
                                                TournamentStates = tournamentStates,
                                                Stat = stat,
                                                LayoutOrder = index
                                            })
                                    end
                                )
                            }
                        }),
                        scope:TournamentLeaderboard({
                            TournamentStates = tournamentStates,
                            Theme = "DarkGray",
                            UIScale = props.UIScale,
                            LayoutOrder = 10,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        Back = scope:Computed(function(use, scope: typeof(scope))
                            if use(isLocked) then
                                return
                            end

                            return scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 64),
                                Text = "Back",
                                TextSize = 24,
                                Gradient = Colors.Gradients.Grey,
                                LayoutOrder = 100,

                                [OnEvent("Activated")] = function()
                                    selectedId:set(nil)
                                end
                            })
                        end)
                    }
                end
            end)
        }
    }))
end
