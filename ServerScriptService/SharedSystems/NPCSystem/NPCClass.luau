local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Areas = require(ReplicatedStorage.Shared.Information.Areas)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local ShopClass = require(ServerScriptService.LobbySystems.ShopSystem.ShopHandler.ShopClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local replicaToken = ReplicaService.Token("NPCData")
local activeNPCs = {}

local NPCClass = {}
NPCClass.__index = NPCClass

export type SubTextParameters = {
    Text: string,
    Icon: string?,
    Gradient: ColorSequence?
}
export type Parameters = {
    Name: string,
    Gradient: ColorSequence?,
    CFrame: CFrame?,
    Dialogue: Types.DialogueBlock?,
    Actions: {}?,
    ExtraData: { any },
    Animation: string?,
    TeleportAllowed: boolean?,

    -- Displayed Model
    Unit: string?,
    Skin: string?
}

export type Class = typeof(setmetatable(
    {} :: {
        Parameters: Parameters,
        Replica: ReplicaService.Replica,
        Maid: Maid.Class
    },
    NPCClass
))

function NPCClass.new(id: string, params: Parameters): Class
    local self = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                Name = params.Name,
                Gradient = params.Gradient,
                CFrame = params.CFrame,
                Dialogue = nil,
                Actions = nil,
                ExtraData = params.ExtraData or {},
                Animation = params.Animation,
                SubText = {},
                Unit = params.Unit,
                Skin = params.Skin
            }
        }),

        TeleportAllowed = false,
        TeleportParameters = {},
        NavigatingPlayers = {},

        Parameters = params,
        Maid = Maid.new()
    }, NPCClass) :: Class

    if params.Dialogue then
        self:SetDialogue(params.Dialogue)
    end
    if params.Actions then
        self:SetActions(params.Actions)
    end

    activeNPCs[id] = self
    self.Maid:GiveTask(function()
        activeNPCs[id] = nil
    end)

    return self
end

function NPCClass.Initialize(self: Class)
    self.Replica:Replicate()
end

function NPCClass.GetName(self: Class): string
    return self.Replica.Data.Name
end

function NPCClass.SetName(self: Class, name: string)
    self.Replica:Set({ "Name" }, name)
end

function NPCClass.GetCFrame(self: Class): CFrame
    return self.Replica.Data.CFrame
end

function NPCClass.SetCFrame(self: Class, cframe: CFrame)
    self.Replica:Set({ "CFrame" }, cframe)
end

function NPCClass.IsTeleportAllowed(self: Class, player: Player): boolean
    if not self.TeleportAllowed then
        return false
    end
    if not ReplicaUtils:IsReplicatingTo(self.Replica, player) then
        return false
    end
    return true
end

function NPCClass.SetTeleportAllowed(self: Class, isAllowed: boolean, info: Areas.AreaInfo?)
    self.TeleportAllowed, self.TeleportParameters = isAllowed, info or {}
end

function NPCClass.GetTeleportParameters(self: Class): Areas.AreaInfo
    return TableUtils.Merge(self.TeleportParameters, {
        CFrame = self:GetCFrame() * CFrame.new(0, 1, -4) * CFrame.fromOrientation(0, math.pi, 0)
    })
end

function NPCClass.GetGradient(self: Class): ColorSequence
    return self.Replica.Data.Gradient
end

function NPCClass.SetGradient(self: Class, gradient: ColorSequence)
    self.Replica:Set({ "Gradient" }, gradient)
end

function NPCClass.SetDialogue(self: Class, dialogue: Types.DialogueBlock?)
    -- Automatically set dialogue to NPC's unit/name
    if type(dialogue) == "table" then
        dialogue = TableUtils.Merge({
            Name = self.Parameters.Name,
            Unit = self.Parameters.Unit,
            Skin = self.Parameters.Skin,
            Gradient = self.Parameters.Gradient
        }, dialogue)
    end
    self.Replica:Set({ "Dialogue" }, dialogue)
end

function NPCClass.SetActions(self: Class, actions: {})
    self.Replica:Set({ "Actions" }, actions)
end

function NPCClass.SetShop(self: Class, props: ShopClass.Properties?): ShopClass.Class?
    if self.Shop then
        self.Shop:Destroy()
    end
    if props then
        -- Automatically add NPC's unit to all shops
        local shops = table.clone(props.Shops or {})
        props.Shops = shops

        for shopKey, shopInfo in shops do
            shops[shopKey] = TableUtils.Merge(shopInfo, {
                FeaturedAsset = self.Parameters.Skin or self.Parameters.Unit
            })
        end

        local shop = ShopClass.new(props)
        self.Maid:GiveTask(shop)
        self.Shop = shop
    end
    return self.Shop
end

-- Sub Texts
function NPCClass.GetSubText(self: Class): { SubTextParameters }
    return self.Replica.Data.SubText
end

function NPCClass.SetSubText(self: Class, subText: { SubTextParameters })
    self.Replica:Set({ "SubText" }, subText)
end

-- Adds a label underneath the NPC's name, used to label the NPC's purpose(s) Up to 3 sub
-- texts can be displayed at once.
function NPCClass.AddSubText(self: Class, parameters: SubTextParameters)
    local subtext = self:GetSubText()
    assert(#subtext < 3, `More than 3 subtexts are not supported`)

    self.Replica:TableInsert({ "SubText" }, parameters)
end

function NPCClass.RemoveSubText(self: Class, parameters: SubTextParameters)
    local subtext = self:GetSubText()
    local index = table.find(subtext, parameters)
    if index then
        self.Replica:TableRemove({ "SubText" }, parameters)
    end
end

function NPCClass.LoadInfo(self: Class, npcInfo: {})
    local assetName = npcInfo.Skin or npcInfo.Unit
    if assetName then
        self:SetName(Information:GetAssetDisplayName(assetName))
    end

    for index = 1, 3 do
        local subTextParameters = {}

        for _, parameter in { "Text", "Icon", "Gradient" } do
            local attributeIndex = if index == 1 then "" else index
            local attribute = `Sub{parameter}{attributeIndex}`
            local value = npcInfo[attribute]
            if value then
                subTextParameters[parameter] = value
            end
        end
        if next(subTextParameters) then
            if not self:GetGradient() and subTextParameters.Gradient then
                self:SetGradient(subTextParameters.Gradient)
            end
            self:AddSubText(subTextParameters)
        end
    end
end

function NPCClass.NavigatePlayer(self: Class, player: Player)
    if self.NavigatingPlayers[player] then
        return
    end

    self.NavigatingPlayers[player] = true

    Nodes.SET_PLAYER_NAVIGATION:FireSelf(player, self:GetCFrame(), function()
        self.NavigatingPlayers[player] = nil
    end)
end

function NPCClass.EndPlayerNavigation(self: Class, player: Player)
    if not self.NavigatingPlayers[player] then
        return
    end

    Nodes.CLEAR_PLAYER_NAVIGATION:FireSelf(player)
    self.NavigatingPlayers[player] = nil
end

function NPCClass.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    setmetatable(self :: any, nil)
    table.clear(self :: any)
end

function NPCClass.GetFromID(id: string): Class?
    return activeNPCs[id]
end

function NPCClass.GetAll(): { [string]: Class }
    return activeNPCs
end

Nodes.GET_NPC_FROM_ID:IgnoreClient()
Nodes.GET_NPC_FROM_ID:Connect(NPCClass.GetFromID)

return NPCClass
