local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

type Properties = {
    Page: Fusion.UsedAs<string>?,
    Parent: Fusion.Child?,

    OnSelect: (Types.QueueData) -> (),
    OnMatchmake: (Types.QueueData) -> (),
    OnClose: () -> (),
    [any]: any
}
local DefaultProperties = {
    Page = "Entry",
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local maps = Dependencies.Information.Maps:GetOrderedMaps("BossRush")
    local menuStates = {
        SelectedPage = scope:Value(peek(props.Page) or DefaultProperties.Page),
        SelectedMap = scope:GetState("SelectedMap"),
        SelectedGateIndex = scope:Value(1)
    }
    local mapStates = scope:QueueDataProcessor({
        Gamemode = "BossRush",
        MapName = menuStates.SelectedMap,
        GateIndex = menuStates.SelectedGateIndex
    })
    local pageConstructor = scope:ChildOf(script, menuStates.SelectedPage)

    if not peek(menuStates.SelectedMap) then
        menuStates.SelectedMap:set(maps[1])
    end

    -- Styling
    local _intro = scope:Intro(6)
    local gradient = mapStates.GamemodeGradient
    local deviceScale = scope:DeviceScale()

    -- Actions

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Parent = props.Parent,

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            [Children] = {
                scope:New "UIScale" {
                    Scale = deviceScale
                },
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill,
                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                },
                Content = scope:Construct(
                    pageConstructor,
                    Utils.merge(props, {
                        MenuStates = menuStates,
                        MapStates = mapStates
                    })
                )
            }
        })
    })
end
