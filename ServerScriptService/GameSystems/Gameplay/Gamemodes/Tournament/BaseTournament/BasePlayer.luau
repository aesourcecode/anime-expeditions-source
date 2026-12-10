local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local BaseUnitClass =
    require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Tournament.BaseTournament.BaseUnitClass)

local BasePlayer = {}
BasePlayer.__index = BasePlayer

type BasePlayer = typeof(setmetatable({} :: {}, BasePlayer))
export type Class = BasePlayer & GamePlayerClass.Class
export type Parameters = GamePlayerClass.Parameters

function BasePlayer.new(player: Player, params: GamePlayerClass.Parameters?): Class
    local params: GamePlayerClass.Parameters = TableUtils.Merge(params or {}, {})
    local self = setmetatable(GamePlayerClass.new(player, params) :: any, BasePlayer) :: Class
    setmetatable(BasePlayer, GamePlayerClass)
    return self
end

-- Override GamePlayerClass.CreateUnit to create an ExpeditionUnit
function BasePlayer.CreateUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: string,
    placementCFrame: CFrame,
    forcePlace: boolean?,
    params: {}?
): BaseUnitClass.Class?
    if not unitData then
        warn(`{self.Player.Name} tried to place unit that doesn't exist`)
        return
    end

    local params = params or {}
    local dataCopy = table.clone(unitData)
    local skinName = self.PlayerClass:Get({ "SkinData", unitData.Skin, "Asset" })
    local accessoryName = self.PlayerClass:Get({ "AccessoryData", unitData.Accessory, "Asset" })
    local aoeColor = self.PlayerClass:Get({ "ProfileData", "EquippedAOEColor" })

    local isTraitless = self.GameClass.GameModifiers:Get("Traitless")
    dataCopy.Trait = if isTraitless then nil else dataCopy.Trait

    return BaseUnitClass.new({
        Owner = self.Player,
        GamePlayerID = tostring(self.Replica.Id),
        CFrame = placementCFrame,
        UnitData = dataCopy,
        UnitID = unitId,

        SkinName = skinName,
        AccessoryName = accessoryName,
        AOEColor = aoeColor,
        CanRelocate = false,
        CanNeverRelocate = false, -- also blocks relocation granted by a unit's kit if true
        IsClone = params.IsClone,
        IsSubUnit = params.IsSubUnit,

        EquipmentData = dataCopy.EquipmentData,

        GameClass = self.GameClass,
        MapClass = self.GameClass.MapClass,
        GamePlayerClass = self,

        GameID = self:GetGameID(),
        MapID = self.MapID,
        TimeManager = self.TimeManager,
        MaxUpgrade = params.MaxUpgrade,
        SelectedOnPlacement = params.SelectedOnPlacement
    } :: BaseUnitClass.Parameters)
end

return BasePlayer
