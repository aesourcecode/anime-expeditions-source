--[[

PocketRiftUse

Opens an owned pocket rift after validating the player's lobby, clear and inventory state.
The player composition root supplies this operation without making PlayerClass load rifts.

--]]

const PlayerClass = require("@game/ServerStorage/Modules/PlayerClass")

const PocketRiftUse = {}

function PocketRiftUse.use(self: PlayerClass.Class)
    if self:IsInGamePlace() or self:IsInGame() or self:IsInAFKChamber() then
        self:Debounce("OpenPocketRift", 1, function()
            self:SendWarning("You can only open a Pocket Rift in the lobby!")
        end)
        return
    end

    const riftClears = require("@game/ServerScriptService/GameSystems/RiftSystem/RiftClears")
    if not riftClears.CanEnter(self) then
        if riftClears.AtCap(self) then
            self:Debounce("OpenPocketRift", 1, function()
                self:SendWarning("You have already cleared 2 rifts this hour!")
            end)
        else
            self:Debounce("OpenPocketRift", 1, function()
                self:SendWarning("You already have a rift in progress!")
            end)
        end
        return
    end

    const character = self.Player.Character
    if not character or not character.Parent or not character.PrimaryPart then
        self:Debounce("OpenPocketRift", 1, function()
            self:SendWarning("You need a character to open a Pocket Rift!")
        end)
        return
    end

    const assetLoader = require("@game/ReplicatedStorage/Shared/AssetLoader")
    if not assetLoader:GetAsset("StarrkRift", nil, "Rift") then
        warn(`no rift model named StarrkRift`)
    end

    const riftClass = require("@game/ServerScriptService/GameSystems/RiftSystem/RiftClass")
    const starrkRiftInfo = require("@game/ReplicatedStorage/Shared/Information/Events/StarrkRift")
    -- The rift would be hidden from its own owner, so the item isn't spent.
    if not riftClass.IsRevealedFor(starrkRiftInfo.TutorialReveal, self.Player) then
        self:Debounce("OpenPocketRift", 1, function()
            self:SendWarning("Finish your tutorial quests to unlock Rifts!")
        end)
        return
    end
    if riftClass.HasOpenPocketRift(self.Player) then
        self:Debounce("OpenPocketRift", 1, function()
            self:SendWarning("You already have a Pocket Rift open!")
        end)
        return
    end

    if not self:HasSufficientAsset("PocketRift", 1) then
        return
    end

    const rift = riftClass.new({
        RiftName = "StarrkRift",
        Owner = self.Player,
        SpawnCFrame = character:GetPivot(),
        AppearOnSpawn = true,
        MaxPlayers = starrkRiftInfo.FullPartyCount,
        QueueData = {
            Gamemode = "Rift",
            MapName = "StarrkRift",
            ActName = "Act 1",
            Difficulty = "Hard"
        },
        StartDuration = starrkRiftInfo.StartDuration,
        FullPartyStartDuration = starrkRiftInfo.FullPartyStartDuration,
        FullPartyCount = starrkRiftInfo.FullPartyCount,
        ActionText = "Join Rift",
        TutorialReveal = starrkRiftInfo.TutorialReveal
    })
    if not rift then
        self:Debounce("OpenPocketRift", 1, function()
            self:SendWarning("You already have a Pocket Rift open!")
        end)
        return
    end

    const removed = self:TryRemoveItem("PocketRift", 1, { SourceType = "PocketRift" })
    if not removed then
        rift:Destroy()
        return
    end
    print(`{self.Player.Name} opened a pocket rift`)
end

return PocketRiftUse
