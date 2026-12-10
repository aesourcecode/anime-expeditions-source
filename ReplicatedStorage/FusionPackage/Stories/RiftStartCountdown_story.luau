local Players = game:GetService("Players")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GamemodeEntry = require(Package.Components.Menu.PartyView.GamemodeEntry),
    PartyDataProcessor = require(Package.Components.Processors.PartyData),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local endTime = scope:Value(os.time() + 90)
    local isLeader = scope:Value(true)
    local status = scope:Value("Preview only. Actions do not start a match.")
    local previewScale = scope:Value(0.85)
    local queueData = {
        Gamemode = "Rift",
        MapName = "StarrkRift",
        ActName = "Act 1",
        Difficulty = "Hard"
    }
    local partyStates = scope:PartyDataProcessor({
        PartyData = {
            Leader = Players.LocalPlayer,
            Players = { Players.LocalPlayer },
            MaxPlayers = 4,
            IsPublic = true,
            QueueData = queueData
        }
    })
    partyStates.IsLeader = isLeader
    local mapStates = scope:QueueDataProcessor(queueData)

    for _, action in
        {
            "StartGame",
            "DisbandParty",
            "PromptInvitePlayer",
            "TogglePublicParty",
            "ChangeGamemode",
            "PartyRemovePlayer"
        }
    do
        scope:BindAction(action, function()
            status:set(action .. " requested (preview only)")
        end)
    end

    local controls = {
        {
            "Reset 1:30",
            function()
                endTime:set(os.time() + 90)
            end
        },
        {
            "Full Party 0:10",
            function()
                endTime:set(os.time() + 10)
            end
        },
        {
            "Expired",
            function()
                endTime:set(os.time() - 1)
            end
        },
        {
            "No Timer",
            function()
                endTime:set(nil)
            end
        },
        {
            "Host / Member",
            function()
                isLeader:set(not Fusion.peek(isLeader))
            end
        },
        {
            "Small / Normal",
            function()
                previewScale:set(if Fusion.peek(previewScale) == 0.85 then 0.6 else 0.85)
            end
        }
    }

    scope:New "Frame" {
        Name = "RiftCountdownPreview",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Colors.LightBlack,
        Parent = target,

        [Children] = {
            scope:Block({
                Position = UDim2.fromOffset(16, 16),
                Size = UDim2.new(1, -32, 0, 36),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),

                [Children] = scope:ForPairs(controls, function(use, scope, index, control)
                    return index,
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(148, 36),
                            Text = control[1],
                            TextSize = 16,
                            Gradient = Colors.Gradients.Grey,
                            LayoutOrder = index,
                            [OnEvent("Activated")] = control[2]
                        })
                end)
            }),
            scope:New "Frame" {
                Name = "Canvas",
                Size = UDim2.new(1, 0, 1, -112),
                Position = UDim2.fromOffset(0, 64),
                BackgroundTransparency = 1,

                [Children] = scope:New "Frame" {
                    Size = UDim2.fromOffset(800, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:New "UIScale" { Scale = previewScale },
                        scope:GamemodeEntry({
                            PartyStates = partyStates,
                            MapStates = mapStates,
                            QueueData = queueData,
                            RiftEndTime = endTime
                        })
                    }
                }
            },
            scope:StyledTextLabel({
                Size = UDim2.new(1, -32, 0, 32),
                Position = UDim2.new(0, 16, 1, -40),
                Text = status,
                TextSize = 16,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
            })
        }
    }

    return function()
        scope:doCleanup()
    end, {
        EndTime = endTime,
        IsLeader = isLeader,
        PreviewScale = previewScale
    }
end
