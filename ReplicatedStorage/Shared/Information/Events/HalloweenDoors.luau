local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Images = require(FusionPackage:WaitForChild("Images"))
local Types = require(ReplicatedStorage.Shared.Types)
local BaseEvent = require(script.Parent.Base)

local Event = {
    DataKey = script.Name,
    Version = 2,
    HideFromMenu = true,

    QuestCategories = { script.Name },

    DisplayName = "Trick or Treat",
    Descriptions = {
        [1] = {
            Text = "Ethereal doors appear along the lobby walls. Open one for a Trick or a Treat!",
            Item = "CandyCorn"
        }
    },
    RewardPreview = {
        -- { Asset = "CandyCorn" },
    },

    TrickChance = 0.1, --.1,
    DoorTreatAmount = 10,
    RandomSpawnChance = 0.5,
    TreatCooldownDuration = 45, --5,--60,
    TrickCooldownDuration = 60 * 10, --10,--,
    DoorBusyDuration = 3,

    -- Overhead label above each door, drawn by the NpcOverhead component
    DoorLabel = {
        Text = "Trick or Treat!",
        Gradient = Colors.Gradients.HalloweenTrick,
        SubText = "Knock for rewards!",
        SubIcon = Images.Icons_26px.Gift,
        SubGradient = Colors.Gradients.Orange,
        -- Swapped in on the client while this player's door is on cooldown
        CooldownText = "Ready in %s",
        CooldownIcon = Images.Icons_26px.Clock,
        CooldownGradient = Colors.Gradients.Purple
    },

    -- Team choice on the Trick stage until the game starts. Every run starts on the first
    -- one.
    TeamModes = { "Preset", "Own" },

    -- The preset team
    HotbarInfo = {
        [1] = {
            Asset = "Tobirama",
            EquipmentData = {
                ["1"] = nil,
                ["2"] = nil,
                ["3"] = nil
            }
        },
        [2] = {
            Asset = "RockLee",
            EquipmentData = {
                ["1"] = nil,
                ["2"] = nil,
                ["3"] = nil
            }
        },
        [3] = {
            Asset = "TrunksEVO",
            EquipmentData = {
                ["1"] = nil,
                ["2"] = nil,
                ["3"] = nil
            }
        },
        [4] = {
            Asset = "KenpachiEVO",
            EquipmentData = {
                ["1"] = {
                    Asset = "KenpachiEquipment2",
                    Stats = {
                        [1] = { Type = 1, Value = 1 },
                        [2] = { Type = 1, Value = 1 }
                    }
                },
                ["2"] = nil,
                ["3"] = nil
            }
        },
        [5] = {
            Asset = "Senku",
            Trait = "Investor",
            EquipmentData = {
                ["1"] = {
                    Asset = "EconomistsCoinEquipment",
                    Passives = {
                        [1] = { Type = 1, Values = { 1 } }
                    }
                },
                ["2"] = nil,
                ["3"] = nil
            }
        }
    },

    StandDistance = 1.75,
    -- Door pivot sits below the walkable floor; HRP Y = door pivot Y + this.
    StandYOffset = 3,

    KnockingDuration = 2,
    OpeningDoorDuration = 2.3,
    DoorCloseDuration = 2.15,
    SuckedInHideDelay = 1.8,
    TrickCloseDelay = 1.5,
    TrickMusic = "HalloweenDoorTrick",
    MusicDuckVolume = 0.2,
    MusicDuckFade = 0.15,

    Schedule = {
        {
            StartUpdate = 5,
            EndUpdate = 6
        }
    },

    MapName = "SchoolGrounds",
    Unit = "Luffy",
    Gradient = Colors.Gradients.Orange,
    Label = "Halloween Event",
    LayoutOrder = -50
}
Event.__index = BaseEvent
setmetatable(Event, Event)

-- Stand in front of the door: XZ from pivot look, Y from StandYOffset.
function Event:GetDoorStandCFrame(doorModel: Model): CFrame
    local doorPivot = doorModel:GetPivot()
    local look = doorPivot.LookVector
    local flatLook = Vector3.new(look.X, 0, look.Z)
    if flatLook.Magnitude < 0.001 then
        local right = doorPivot.RightVector
        flatLook = Vector3.new(right.X, 0, right.Z)
    end
    if flatLook.Magnitude < 0.001 then
        flatLook = Vector3.zAxis
    end
    flatLook = flatLook.Unit

    local standDistance = self.StandDistance or 4
    local standYOffset = self.StandYOffset or 3.5
    local doorPosition = doorPivot.Position
    local standY = doorPosition.Y + standYOffset
    local standPosition =
        Vector3.new(doorPosition.X + flatLook.X * standDistance, standY, doorPosition.Z + flatLook.Z * standDistance)
    local faceTarget = Vector3.new(doorPosition.X, standY, doorPosition.Z)
    return CFrame.lookAt(standPosition, faceTarget)
end

function Event:GetKnockOpenDuration(): number
    return self.OpeningDoorDuration or self.KnockOpenDuration or 4.4
end

function Event:GetOpeningDoorDuration(): number
    return self:GetKnockOpenDuration()
end

function Event:GetKnockingDuration(): number
    return self.KnockingDuration
end

function Event:GetDoorCloseDuration(): number
    return self.DoorCloseDuration
end

function Event:GetTrickCloseDelay(): number
    return self.TrickCloseDelay
end

function Event:GetSuckedInHideDelay(): number
    return self.SuckedInHideDelay
end

function Event:GetTrickTeleportDelay(): number
    return self:GetKnockOpenDuration() + self:GetTrickCloseDelay() + self:GetDoorCloseDuration()
end

function Event:GetTreatSequenceDuration(): number
    return self:GetKnockOpenDuration() + self:GetTrickCloseDelay() + self:GetDoorCloseDuration()
end

-- Random Story map, final act. The rest of the settings are on Information.Gamemodes
-- "HalloweenTrick"
function Event:GetTrickQueueData(seed: number?): Types.QueueData
    local Maps = require(ReplicatedStorage.Shared.Information.Maps)
    local mapName = "SchoolGrounds"
    if RunService:IsRunning() then
        mapName = Maps:GetRandomMap("Story", seed or os.clock()) or mapName
    end

    local orderedActs = Maps:GetOrderedActs("Story", mapName)
    local actName = orderedActs[#orderedActs] or "Act 1"

    return {
        Gamemode = "HalloweenTrick",
        MapName = mapName,
        ActName = actName,
        Difficulty = "Hard"
    }
end

return Event
