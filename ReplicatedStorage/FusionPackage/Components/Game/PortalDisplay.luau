local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local currentCamera = workspace.CurrentCamera

local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    PlayerIcon = require(Package.Components.Icons.Player),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    PortalLivesLabel = require(Package.Components.Labels.StyledIconLabel.PortalLives),
    PortalAugmentsLabel = require(Package.Components.Labels.StyledIconLabel.PortalAugments),
    GameModifierLabel = require(Package.Components.Labels.StyledIconLabel.GameModifier),
    EnemyResistanceLabel = require(Package.Components.Labels.StyledIconLabel.EnemyResistance),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    PartyDataProcessor = require(Package.Components.Processors.PartyData)
}
export type Properties = {
    Adornee: Fusion.UsedAs<Instance>?,
    Data: Fusion.UsedAs<{}?>
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local isVisible = scope:Value(false)

    local maxDistance = scope:AttributeOf(props.Adornee, "MaxDistance")
    local cameraCFrame = scope:PropertyOf(currentCamera, "CFrame")
    local adorneeCFrame = scope:KeyOf(props.Data, "CFrame")

    local function updateVisibility()
        local maxDistance = peek(maxDistance) or 75
        local adorneeCFrame = peek(adorneeCFrame) or CFrame.identity
        local cameraCFrame = peek(cameraCFrame) or CFrame.identity
        local magnitude = (adorneeCFrame.Position - cameraCFrame.Position).Magnitude
        isVisible:set(magnitude <= maxDistance)
    end
    scope:Observer(adorneeCFrame):onBind(function()
        Utils.debounceCall(0.5, true, updateVisibility)
    end)
    scope:Observer(cameraCFrame):onChange(function()
        Utils.debounceCall(0.5, true, updateVisibility)
    end)

    scope
        :Observer(scope:Computed(function(use, scope: typeof(scope))
            if not use(isVisible) then
                return
            end

            local osTime = scope:ServerTime()
            local screenParent = scope:ChildOf(props.Adornee, "GuiPart")
            local portalData = scope:KeyOf(props.Data, "QueueData", "PortalData")
            local partyId = scope:KeyOf(props.Data, "PartyId")
            local partyData = scope:KeyOf(Dependencies.PublicParties, scope:ToString(partyId))

            local portalStates = scope:PortalProcessor({ Data = portalData })
            local partyStates = scope:PartyDataProcessor({ PartyData = partyData })
            local mapQueueData = scope:Computed(function(use)
                local data = use(props.Data) or {}
                if data.RiftName == "KaijuEventRift" then
                    return data.QueueData
                end
                return use(portalStates.QueueData)
            end)
            local mapStates = scope:QueueDataProcessor(mapQueueData)
            local orderedGameModifiers = scope:OrderedKeys(mapStates.GameModifiers)

            scope
                :Observer(scope:ForPairs(
                    { Enum.NormalId.Front, Enum.NormalId.Back },
                    function(use, scope: typeof(scope), index: number, normalId: Enum.NormalId)
                        return index,
                            scope:New "SurfaceGui" {
                                LightInfluence = 0,
                                Brightness = 1.5,
                                PixelsPerStud = 60,
                                ClipsDescendants = false,
                                Adornee = screenParent,
                                Face = normalId,
                                ZOffset = 1,
                                Parent = props.Parent,

                                [Children] = scope:Block({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 12),

                                    [Children] = {
                                        scope:Block({
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                            [Children] = {
                                                GamemodeIcon = scope:Icon_26px({
                                                    Icon = Images.Icons_26px.Portal,
                                                    ImageGradient = mapStates.GamemodeGradient
                                                }),
                                                Gamemode = scope:GlowTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = mapStates.GamemodeDisplayName,
                                                    TextSize = 20,
                                                    TextTransparency = 0.1,
                                                    TextGradient = mapStates.GamemodeGradient,
                                                    GradientRotation = 90,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                    LayoutOrder = 10
                                                })
                                            }
                                        }),
                                        Name = scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = mapStates.Label,
                                            TextSize = 20,
                                            TextTransparency = 0.1,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            TextWrapped = true,
                                            LayoutOrder = 20,

                                            [Children] = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 4)
                                                }
                                            }
                                        }),
                                        Labels = scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            Padding = UDim.new(0, 8),
                                            Wraps = true,
                                            LayoutOrder = 30,

                                            [Children] = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 4),
                                                    PaddingBottom = UDim.new(0, 4)
                                                },
                                                scope:Computed(function(use, scope: typeof(scope))
                                                    if not use(portalData) then
                                                        return
                                                    end

                                                    return scope:PortalLivesLabel({
                                                        PortalStates = portalStates
                                                    })
                                                end),
                                                scope:PortalAugmentsLabel({
                                                    PortalStates = portalStates,
                                                    LayoutOrder = 10
                                                }),
                                                Resistances = scope:ForPairs(
                                                    scope:StableKeys(mapStates.EnemyResistances),
                                                    function(use, scope: typeof(scope), resistance: string)
                                                        local value =
                                                            scope:KeyOf(mapStates.EnemyResistances, resistance)

                                                        return resistance,
                                                            scope:EnemyResistanceLabel({
                                                                ResistanceType = resistance,
                                                                ResistanceAmount = value,
                                                                HasTooltip = true,
                                                                LayoutOrder = scope:Computed(function(
                                                                    use,
                                                                    scope: typeof(scope)
                                                                )
                                                                    local value = use(value) or 100
                                                                    return 10000 + value
                                                                end)
                                                            })
                                                    end
                                                ),
                                                GameModifiers = scope:ForPairs(
                                                    scope:StableKeys(orderedGameModifiers),
                                                    function(use, scope: typeof(scope), index: number)
                                                        local modifier = scope:KeyOf(orderedGameModifiers, index)
                                                        local value = scope:KeyOf(mapStates.GameModifiers, modifier)

                                                        return index,
                                                            scope:GameModifierLabel({
                                                                Modifier = modifier,
                                                                Value = value,
                                                                HasTooltip = true,
                                                                LayoutOrder = 20000 + index
                                                            })
                                                    end
                                                )
                                            }
                                        }),
                                        Players = scope:Block({
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Padding = UDim.new(0, 6),
                                            LayoutOrder = 50,

                                            [Children] = {
                                                scope:ForPairs(
                                                    table.create(4, true),
                                                    function(use, scope: typeof(scope), index: number)
                                                        local player = scope:KeyOf(partyStates.Players, index)
                                                        local hasPlayer = scope:IsValid(player, "Instance")

                                                        return index,
                                                            scope:PlayerIcon({
                                                                Size = UDim2.fromOffset(48, 48),
                                                                Player = player,
                                                                BackgroundTransparency = 0.25,
                                                                BackgroundColor3 = Colors.Black,

                                                                [Keys.Tooltip] = scope:PropertyOf(player, "Name"),

                                                                [Children] = {
                                                                    scope:New "UICorner" {
                                                                        CornerRadius = UDim.new(0, 6)
                                                                    },
                                                                    scope:Computed(function(use, scope: typeof(scope))
                                                                        if not use(hasPlayer) then
                                                                            return
                                                                        end

                                                                        return scope:Stroke({
                                                                            Thickness = 2,
                                                                            Inset = 2,
                                                                            Color = Colors.DarkerGray,
                                                                            CornerRadius = UDim.new(0, 6)
                                                                        })
                                                                    end)
                                                                }
                                                            })
                                                    end
                                                )
                                            }
                                        }),
                                        TimeLeft = scope:LabeledBar({
                                            Size = UDim2.new(1, 0, 0, 12),
                                            Visible = scope:Computed(function(use)
                                                local portalData = use(props.Data) or {}
                                                return portalData.EndTime ~= nil
                                            end),
                                            Text = scope:Computed(function(use)
                                                local osTime = use(osTime)
                                                local portalData = use(props.Data) or {}
                                                local endTime = portalData.EndTime
                                                if not endTime then
                                                    return ""
                                                end
                                                local timeLeft = endTime - osTime

                                                if timeLeft > 0 then
                                                    local formattedTime = Utils.formatTime(timeLeft, 1, "Short")
                                                    return `Expires in {formattedTime}`
                                                end
                                                return "Expired..."
                                            end),
                                            Progress = scope:Computed(function(use)
                                                local osTime = use(osTime)
                                                local portalData = use(props.Data) or {}
                                                local startTime = portalData.StartTime or osTime
                                                local endTime = portalData.EndTime or osTime

                                                local duration = math.max(endTime - startTime, 1)
                                                local timeLeft = endTime - osTime
                                                return timeLeft / duration
                                            end),
                                            Gradient = mapStates.GamemodeGradient,
                                            LayoutOrder = 40
                                        })
                                    }
                                })
                            }
                    end
                ))
                :onChange(function() end)
        end))
        :onChange(function() end)
end
