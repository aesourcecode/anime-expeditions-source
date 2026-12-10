local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ProgressBar = require(Package.Components.Gamemodes.Expedition.ProgressBar),
    GamemodeProcessor = require(Package.Components.Gamemodes.Expedition.GamemodeProcessor),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = StyledBlock.Properties & {
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local gamemodeStates = scope:GamemodeProcessor()
    local isAtCheckpoint = scope:IsEqual(gamemodeStates.Status, "Checkpoint")
    local isAtEncounter = scope:IsEqual(gamemodeStates.Status, "Encounter")
    local isGameActive = scope:KeyOf(Dependencies.GameState, "Active")
    local checkpointIndex = gamemodeStates.CurrentIndex
    local totalNodes = gamemodeStates.TotalNodes

    local droppedRewards = scope:KeyOf(Dependencies.GamePlayerState, "DroppedRewards")
    local totalRewards = scope:Computed(function(use)
        local extraction = use(gamemodeStates.RewardPreview) or {}
        local dropped = use(droppedRewards) or {}
        local merged = {}
        local lookup = {}

        for _, v in { extraction, dropped } do
            for _, entry in v do
                local key = entry.Asset

                if lookup[key] then
                    local currAmount = lookup[key].Amount or 0
                    lookup[key].Amount = currAmount + (entry.Amount or 0)
                    continue
                end

                local copy = { Asset = entry.Asset, Amount = entry.Amount or 0 }
                lookup[key] = copy
                table.insert(merged, copy)
            end
        end

        return merged
    end)

    -- Styling
    local _intro = scope:Intro(12)

    -- Functions
    local actionFunctions = {
        Extract = function(action: string)
            scope:ConfirmationPrompt({
                Title = "Extraction",
                Icon = Images.Icons_26px.Exit,
                Text = "Are you sure you would like to end this run?",
                SubText = "You will receive all of the following rewards!",
                Assets = totalRewards,

                DeclineText = "Extract",
                OnDecline = Actions.Expedition_Extract,
                OnCancel = function() end
            })
        end,
        Continue = function(action: string)
            local promptScope = scope.scoped(Fusion, State, Components)
            local nodeDisplayName = promptScope:TKeyOf(Dependencies.Information.Expeditions.Nodes, {
                gamemodeStates.CurrentNodeType
            }, "node")

            scope:ConfirmationPrompt({
                Title = "Continue Expedition",
                Icon = Images.Icons_26px.Wagon,
                Text = promptScope:Output(
                    string.format,
                    "Are you sure you would like to leave this %s?",
                    nodeDisplayName
                ),
                SubText = "You will immediately begin traveling to the next node!",

                AcceptText = "Continue",
                OnAccept = Actions.Expedition_Continue,
                OnCancel = function() end,
                OnClose = function()
                    promptScope:doCleanup()
                end
            })
        end
    }

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            EncounterActions = scope:Computed(function(use, scope: typeof(scope))
                if not use(isGameActive) or not use(isAtEncounter) then
                    return
                end
                return scope:BlackBlock({
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 8),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 8),
                            PaddingRight = UDim.new(0, 8),
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8)
                        },
                        scope:ForPairs(
                            { "Continue" },
                            function(use, scope: typeof(scope), index: number, action: string)
                                return index,
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(200, 56),
                                        Text = scope:Switch(action)({
                                            Default = action
                                        }),
                                        TextSize = 24,
                                        Icon = scope:Switch(action)({
                                            Extract = Images.Icons_26px.Close,
                                            Continue = Images.Icons_26px.Check
                                        }),
                                        Gradient = scope:Switch(action)({
                                            Extract = Colors.Gradients.Red,
                                            Continue = Colors.Gradients.Green
                                        }),
                                        LayoutOrder = index * 10,

                                        [OnEvent("Activated")] = actionFunctions[action]
                                    })
                            end
                        )
                    }
                })
            end),
            CheckpointActions = scope:Computed(function(use, scope: typeof(scope))
                if use(isGameActive) and use(isAtCheckpoint) then
                    return scope:BlackBlock({
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:ForPairs(
                                { "Extract", "Continue" },
                                function(use, scope: typeof(scope), index: number, action: string)
                                    local isVisible = scope:Computed(function(use)
                                        if action == "Extract" then
                                            local totalNodes = use(totalNodes) or 0
                                            return totalNodes > 0
                                        end
                                        return true
                                    end)

                                    return index,
                                        scope:Computed(function(use, scope: typeof(scope))
                                            if use(isVisible) then
                                                return scope:PrimaryButton({
                                                    Size = UDim2.fromOffset(200, 56),
                                                    Text = scope:Switch(action)({
                                                        Default = action
                                                    }),
                                                    TextSize = 24,
                                                    Icon = scope:Switch(action)({
                                                        Extract = Images.Icons_26px.Close,
                                                        Continue = Images.Icons_26px.Check
                                                    }),
                                                    Gradient = scope:Switch(action)({
                                                        Extract = Colors.Gradients.Red,
                                                        Continue = Colors.Gradients.Green
                                                    }),
                                                    LayoutOrder = index * 10,

                                                    [OnEvent("Activated")] = actionFunctions[action]
                                                })
                                            end
                                        end)
                                end
                            )
                        }
                    })
                end
            end)
        }
    }))
end
