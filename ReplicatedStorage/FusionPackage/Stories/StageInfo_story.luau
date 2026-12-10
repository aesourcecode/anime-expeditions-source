local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StageInfo = require(Package.Components.Menu.StageInfo),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local isVisible = scope:Value(true)

    Dependencies.GameState:set({
        Parameters = {
            MapName = "VillainInvasion",
            ActName = "Act 1",
            Difficulty = "Normal",
            Gamemode = "VillainInvasion"
            -- Factions = {"Sword"},
        },
        SessionTime = 125,
        SessionStats = {
            MatchesPlayed = 3,
            MatchesWon = 2,
            MatchesLost = 1
        },
        Cards = {
            "FollowUp3",
            "Economy1",
            "DOT1",
            "ElementTerra2",
            "ElementLight2",
            "ElementLight1",
            "ElementLight2",
            "ElementLight2",
            "ElementLight2"
        }
    })
    Dependencies.GameModifiers:set({
        Traitless = true
    })

    scope:New "Frame" {
        Size = UDim2.fromScale(0, 1),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.new(0, 16, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:New "UIListLayout" {
                Padding = UDim.new(0, 4),
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            scope:PrimaryButton({
                Size = UDim2.fromOffset(160, 48),
                Text = "Test",

                [OnEvent("Activated")] = function()
                    isVisible:set(not peek(isVisible))
                end
            })
        }
    }
    scope:New "ScreenGui" {
        ClipToDeviceSafeArea = false,
        ScreenInsets = Enum.ScreenInsets.None,
        Parent = target,

        [Children] = scope:Computed(function(use, scope: typeof(scope))
            if use(isVisible) then
                return scope:StageInfo({})
            end
        end)
    }

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
