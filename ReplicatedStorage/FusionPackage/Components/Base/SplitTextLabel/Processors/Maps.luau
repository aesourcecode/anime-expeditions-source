local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Constants = require(Package.Constants)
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
    Image = require(Package.Components.Base.Image),
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MapProcessor = require(Package.Components.Processors.Map),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

return function(scope: Fusion.Scope, props: { [any]: any }?)
    local scope = innerScope(scope, Fusion, State, Components)

    local mapData = Dependencies.Information.Maps.MapData
    local gamemodeMaps = scope:Computed(function(use, scope: typeof(scope))
        local mapData = use(mapData) or {}
        local output = {}

        for gamemode, maps in mapData do
            for mapName in maps do
                -- Exclude Trial gamemode, as they conflict with unit names
                if gamemode ~= "Trial" then
                    output[mapName] = {
                        MapName = mapName
                    }
                end
                output[gamemode .. mapName] = {
                    MapName = mapName,
                    Gamemode = gamemode
                }
            end
        end
        return output
    end)
    local stableKeys = scope:StableKeys(gamemodeMaps)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), key: string)
        return `${key}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                local info = scope:KeyOf(gamemodeMaps, key)
                local mapName = scope:KeyOf(info, "MapName")
                local gamemode = scope:KeyOf(info, "Gamemode")

                local mapStates = scope:MapProcessor({
                    MapName = mapName,
                    Gamemode = gamemode
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(mapStates.DisplayName)
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = mapStates.GamemodeGradient,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [Keys.Tooltip] = function(scope: typeof(scope))
                                    local RewardPreview = require(Package.Components.Menu.MapSelection.RewardPreview)

                                    local scope = innerScope(scope, Fusion, State, Components)
                                    local hasPreview = scope:IsValid(mapStates.PreviewImage)
                                    local hasRewards = scope:IsFilled(mapStates.Rewards)

                                    return scope:BaseTooltip({
                                        Title = mapStates.DisplayName,
                                        Subtitle = scope:Computed(function(use)
                                            local gamemodeDisplayName = use(mapStates.GamemodeDisplayName)
                                            if gamemodeDisplayName then
                                                return string.format("%s Map", gamemodeDisplayName)
                                            end
                                            return "Game Map"
                                        end),
                                        SubtitleGradient = mapStates.GamemodeGradient,
                                        SubtitleGradientRotation = 90,
                                        Gradient = mapStates.GamemodeGradient,

                                        BackgroundContent = {
                                            Preview = scope:Computed(function(use, scope: typeof(scope))
                                                if not use(hasPreview) then
                                                    return
                                                end

                                                return scope:Image({
                                                    Size = UDim2.fromScale(1, 1),
                                                    Image = mapStates.PreviewImage,
                                                    ImageTransparency = 0.5,
                                                    GradientTransparency = NumberSequence.new(0, 1),
                                                    GradientRotation = 90,
                                                    ScaleType = Enum.ScaleType.Crop,
                                                    ZIndex = -50,

                                                    [Children] = scope:New "UICorner" {
                                                        CornerRadius = Constants.CornerRadius.Tooltip
                                                    }
                                                })
                                            end)
                                        },
                                        Content = {
                                            Rewards = scope:Computed(function(use, scope: typeof(scope))
                                                if not use(hasRewards) then
                                                    return
                                                end

                                                return RewardPreview(scope, {
                                                    Size = UDim2.fromScale(1, 0),
                                                    MapStates = mapStates,
                                                    SlotSize = 64,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Left
                                                })
                                            end)
                                        }
                                    })
                                end,

                                [OnEvent("Activated")] = function()
                                    local gamemode = peek(gamemode)
                                    local mapName = peek(mapName)
                                    local obtainmentInfo = props and peek(props.ObtainmentInfo)
                                    local actName, difficulty
                                    if
                                        obtainmentInfo
                                        and (obtainmentInfo.Type == "GameDrop" or obtainmentInfo.Type == "EnemyDrop")
                                        and obtainmentInfo.Gamemode == gamemode
                                        and obtainmentInfo.MapName == mapName
                                    then
                                        actName = obtainmentInfo.ActName
                                        difficulty = obtainmentInfo.Difficulty
                                    end
                                    Actions.ViewGamemode(gamemode, mapName, actName, difficulty)
                                    Actions.CloseObtainments()
                                end
                            })
                        })
                    })
                }
            end
    end)
end
