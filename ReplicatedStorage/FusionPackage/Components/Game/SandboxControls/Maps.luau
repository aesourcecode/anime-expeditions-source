local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameMapProcessor = require(Package.Components.Processors.GameMap),
    MapButton = require(Package.Components.Menu.Sandbox.MapButton),
    DropdownButton = require(Package.Components.Menu.Settings.Setting.Dropdown)
}

type Properties = Block.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal
}
local persistentData = {
    ForcedHealth = 0,
    ForcedSpeed = 0,
    HealthMultiplier = 1,
    SpeedMultiplier = 1,
    Shield = 0,
    Amount = 1,
    Modifier1 = nil,
    Modifier2 = nil,
    Modifier3 = nil
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapStates = scope:GameMapProcessor()
    local selectedMap = scope:Value(peek(mapStates.MapName))
    local selectedAct = scope:Value(peek(mapStates.ActName))
    local selectedGamemode = scope:Value(peek(mapStates.MapType))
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
            local previewInfo = mapPreviewInfo[mapName] or {}
            local lowerMap = string.lower(previewInfo.DisplayName or "")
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

    scope:Observer(allowedMaps):onBind(function()
        local allowedMaps = peek(allowedMaps)
        local mapName = peek(selectedMap)
        if not allowedMaps[mapName] then
            selectedMap:set(peek(searchedMaps)[1])
        end
    end)
    scope:Observer(selectedMap):onChange(function()
        local allowedMaps = peek(allowedMaps)
        local mapName = peek(selectedMap)
        local mapInfo = allowedMaps[mapName] or {}
        local acts = mapInfo.ActProgression or {}
        selectedAct:set(acts[1])
    end)

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function onSelectMap()
        local mapName = peek(selectedMap)
        local actName = peek(selectedAct)
        local gamemode = peek(selectedGamemode)
        Actions.Sandbox_SelectMap(gamemode, mapName, actName)
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Left = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:TextBox({
                                Text = searchText,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    Content = scope:DarkGrayScrollingFrame({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticCanvasSize = Enum.AutomaticSize.Y,
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 1,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 12),
                        Wraps = true,

                        Content = {
                            scope:ForPairs(
                                scope:StableKeys(searchedMaps),
                                function(use, scope: typeof(scope), index: number)
                                    local mapName = scope:KeyOf(searchedMaps, index)
                                    local mapInfo = scope:KeyOf(allowedMaps, mapName)
                                    local gamemode = scope:KeyOf(mapInfo, "MapType")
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
                                                selectedGamemode:set(peek(gamemode))
                                            end
                                        })
                                end
                            )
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
                                Disabled = scope:And(
                                    scope:IsEqual(mapStates.MapName, selectedMap),
                                    scope:IsEqual(mapStates.ActName, selectedAct)
                                ),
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
        }
    }))
end
