local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local MapProcessor = require(Package.Components.Processors.Map)
local StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase)
local Components = {
    ActButton = require(Package.Components.Base.PrimaryButton.Act),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    DifficultyButton = require(Package.Components.Base.Button.Difficulty),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    CompassHeader = require(Package.Components.Decals.CompassHeader),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameModifierInfo = require(Package.Components.Menu.MapSelection.GameModifierInfo),
    StageHeader = require(Package.Components.Menu.MapSelection.StageHeader),
    BossPreview = require(Package.Components.Menu.MapSelection.BossPreview),
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = StyledScrollingFrame.Properties & {
    MapStates: MapProcessor.State,
    Gamemode: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    QueueData: Fusion.UsedAs<Types.QueueData?>,

    OnActSelected: (actName: string, gamemode: string) -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(0, 1),
    AutomaticSize = Enum.AutomaticSize.X,
    ScrollBarThickness = 8,
    VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left,
    Padding = UDim.new(0, 12),
    ClipsDescendants = false,
    Intro = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapStates: MapProcessor.State = props.MapStates
    local gamemode = scope:Fallback(props.Gamemode, mapStates.Gamemode)
    local isGamemodeSelected = scope:IsEqual(mapStates.Gamemode, gamemode)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = scope:Fallback(props.Gradient, mapStates.GamemodeGradient)

    -- UI Navigation
    local navigationButton = scope:Value()
    local navigationMapStates = scope:MapProcessor(scope:Merge(mapStates.QueueData, props.QueueData))

    return scope:StyledScrollingFrame(Utils.merge(props, {
        Content = {
            props.Content,

            scope:ForPairs(scope:StableKeys(mapStates.Acts), function(use, scope: typeof(scope), index: number)
                -- States
                local actName = scope:KeyOf(mapStates.Acts, index)
                local isSelected = scope:And(scope:IsEqual(mapStates.ActName, actName), isGamemodeSelected)

                local actStates = scope:MapProcessor({
                    PlayerData = mapStates.PlayerData,
                    MapName = mapStates.MapName,
                    ActName = actName,
                    Difficulty = mapStates.Difficulty,
                    Gamemode = mapStates.Gamemode
                })

                -- Button
                local button = scope:ActButton({
                    Text = tostring(index),
                    Index = index,
                    Gradient = gradient,
                    StarMissionKey = actStates.StarMissionKey,
                    Locked = scope:Not(actStates.ActUnlocked),
                    Selected = isSelected,
                    LayoutOrder = index,
                    ZIndex = -index,

                    [OnEvent("Activated")] = function()
                        props.OnActSelected(peek(actName), peek(mapStates.Gamemode))
                    end
                })

                -- UI Navigation
                local function updateNavigationButton()
                    local navigationActName = peek(navigationMapStates.ActName)
                    local actName = peek(actName)

                    if navigationActName == actName then
                        navigationButton:set(button)
                    end
                end
                scope:Observer(actName):onChange(updateNavigationButton)
                scope:Observer(navigationMapStates.ActName):onBind(updateNavigationButton)

                return index, button
            end)
        },

        [Children] = {
            props[Children],

            UINavigation = scope:Computed(function(use, scope: typeof(scope))
                if use(Shared.UINavigation) ~= "EnterGamemode" then
                    return
                end
                if use(navigationMapStates.MapName) ~= use(mapStates.MapName) then
                    return
                end

                local navigationActName = use(navigationMapStates.ActName) or use(mapStates.ActName)
                local selectedActName = use(mapStates.ActName)
                if navigationActName == selectedActName then
                    return
                end

                scope:HighlightInput({
                    GuiObjects = { navigationButton }
                })
            end)
        }
    }))
end
