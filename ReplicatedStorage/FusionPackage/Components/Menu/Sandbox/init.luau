local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MapButton = require(Package.Components.Menu.Sandbox.MapButton),
    MapProcessor = require(Package.Components.Processors.Map),
    DropdownButton = require(Package.Components.Menu.Settings.Setting.Dropdown)
}

type Properties = {
    OnSelect: ((queueData: Types.QueueData) -> ())?,
    OnClose: (() -> ())?,
    [any]: any
}
local Parameters = {
    Gradient = Colors.Gradients.BrightBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local searchText = scope:Value()
    local mapPreviewInfo = Dependencies.Information.Maps.PreviewInfo
    local orderedGamemodes = Dependencies.Information.Maps.SandboxOrderedGamemodes

    local allowedMaps = Dependencies.Information.Maps:GetSandboxMaps()
    local searchedMaps = scope:Computed(function(use, scope: typeof(scope))
        local allowedMaps = use(allowedMaps)
        local searchText = use(searchText) or ""

        local lowerText = string.lower(searchText)
        local output = {}

        for mapName, mapInfo in allowedMaps do
            local lowerMap = string.lower(mapName)
            if lowerText ~= "" and not string.find(lowerMap, lowerText) then
                continue
            end

            table.insert(output, mapName)
        end
        table.sort(output, function(a, b)
            local infoA, infoB = allowedMaps[a], allowedMaps[b]
            local gamemodeA, gamemodeB = infoA.MapType, infoB.MapType
            local gamemodeOrderA = table.find(orderedGamemodes, gamemodeA) or 1000
            local gamemodeOrderB = table.find(orderedGamemodes, gamemodeB) or 1000
            if gamemodeOrderA ~= gamemodeOrderB then
                return gamemodeOrderA < gamemodeOrderB
            end

            local indexA = infoA.ProgressionIndex or 1
            local indexB = infoB.ProgressionIndex or 1
            if indexA ~= indexB then
                return indexA < indexB
            end

            local previewA = mapPreviewInfo[a] or {}
            local previewB = mapPreviewInfo[b] or {}
            local displayNameA = previewA.DisplayName or ""
            local displayNameB = previewB.DisplayName or ""
            if displayNameA ~= displayNameB then
                return displayNameA < displayNameB
            end
            return a < b
        end)
        return output
    end)

    local selectedMap = scope:Value()
    local selectedAct = scope:Value()
    local selectedGamemode = scope:KeyOf(allowedMaps, selectedMap, "MapType")

    scope:Observer(allowedMaps):onBind(function()
        local allowedMaps = peek(allowedMaps)
        local mapName = peek(selectedMap)
        if not allowedMaps[mapName] then
            selectedMap:set(peek(searchedMaps)[1])
        end
    end)
    scope:Observer(selectedMap):onBind(function()
        local allowedMaps = peek(allowedMaps)
        local mapName = peek(selectedMap)
        local mapInfo = allowedMaps[mapName] or {}
        local acts = mapInfo.ActProgression or {}
        selectedAct:set(acts[1])
    end)

    -- Styling
    local gradient = Parameters.Gradient

    -- Functions
    local function onSelectMap()
        props.OnSelect({
            MapName = peek(selectedMap),
            ActName = peek(selectedAct),
            Gamemode = "Sandbox"
        })
    end

    return scope:Menu({
        Size = UDim2.fromOffset(1200, 720),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Sandbox",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,
        OnClose = props.OnClose,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Vertical,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 12)
            },
            scope:TextBox({
                Text = searchText
            }),
            scope:DarkGrayScrollingFrame({
                Size = UDim2.fromScale(1, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                AutomaticSize = Enum.AutomaticSize.None,
                BackgroundTransparency = 1,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                Wraps = true,

                Content = {
                    scope:ForPairs(scope:StableKeys(searchedMaps), function(use, scope: typeof(scope), index: number)
                        local mapName = scope:KeyOf(searchedMaps, index)
                        local gamemode = scope:KeyOf(allowedMaps, mapName, "MapType")
                        local isSelected = scope:IsEqual(selectedMap, mapName)

                        return index,
                            scope:MapButton({
                                Size = UDim2.new(1 / 3, -24 / 3 - 1, 0, 160),
                                MapName = mapName,
                                Gamemode = gamemode,
                                Selected = isSelected,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    selectedMap:set(peek(mapName))
                                end
                            })
                    end)
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Footer = scope:Block({
                Size = UDim2.new(1, 0, 0, 64),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),

                [Children] = {
                    Act = scope:DropdownButton({
                        Size = UDim2.fromOffset(480, 64),
                        Value = selectedAct,
                        Options = scope:KeyOf(allowedMaps, selectedMap, "ActProgression"),
                        TextSize = 24,
                        Gradient = gradient,
                        FlexMode = Enum.UIFlexMode.Fill,
                        Disabled = scope:Switch(selectedGamemode)({
                            Default = true,
                            Raid = false
                        }),
                        OnChange = function(newValue: any)
                            selectedAct:set(newValue)
                        end
                    }),
                    Select = scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 64),
                        Text = "Select Map",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 100,

                        [OnEvent("Activated")] = onSelectMap,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            })
        }
    })
end
