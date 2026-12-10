local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local TableUtil = require(ReplicatedStorage.Shared.Utils.Table)

local GuildReplicaToken = ReplicaServer.Token("GuildData")

local GuildClass = {}
GuildClass.__index = GuildClass

export type GuildData = {
    Name: string,
    Tag: string,
    Motto: string,
    Image: string,
    ColorPalette: { [string]: any },
    Members: { [string]: { Role: string, Level: number, Exp: number, DonatedGold: number? } },
    GoldVault: number,
    TotalGoldDonated: number,
    Level: number,
    Exp: number,
    TotalExp: number,
    Stats: { [string]: number? },
    Announcements: {
        [number]: {
            Id: string,
            Message: string,
            AuthorId: number,
            CreatedAt: number,
            PinnedAt: number?
        }
    },

    PurchasedProducts: { [string]: number }?,
    ExtraMemberSlots: number?,

    Disbanded: boolean,
    NameKey: string?,

    Version: number, -- Verifying version of data being sent is the updated version
    SeenOps: { [string]: number } -- For sending data cross servers, verifying changes
}

export type Properties = {
    GuildId: string,
    Data: GuildData
}

export type Class = typeof(setmetatable(
    {} :: {
        GuildId: string,
        Replica: ReplicaServer.Replica,
        Players: { [Player]: true },
        Maid: Maid.Class
    },
    GuildClass
))

function GuildClass.new(params: Properties)
    local self: Class = setmetatable({
        GuildId = params.GuildId,
        Players = {},

        Replica = ReplicaServer.New({
            Token = GuildReplicaToken,
            Tags = { GuildId = params.GuildId },
            Data = GuildClass.GetReplicaData(params.GuildId, params.Data)
        }),

        Maid = Maid.new()
    }, GuildClass)

    return self
end

function GuildClass.GetGuildID(self: Class): string
    return self.GuildId
end

function GuildClass.AddPlayer(self: Class, player: Player)
    if self.Players[player] then
        return
    end
    self.Players[player] = true
    self.Replica:Subscribe(player)
end

function GuildClass.RemovePlayer(self: Class, player: Player)
    if not self.Players[player] then
        return
    end
    self.Players[player] = nil
    self.Replica:Unsubscribe(player)
end

function GuildClass.IsEmpty(self: Class): boolean
    return next(self.Players) == nil
end

function GuildClass.GetReplicaData(guildId: string, data: GuildData): {}
    return {
        Id = guildId,
        Name = data.Name,
        Motto = data.Motto,
        Image = data.Image,
        ColoredImage = data.ColoredImage,
        ColorPalette = TableUtil.Copy(data.ColorPalette, true),
        Level = data.Level,
        Exp = data.Exp,
        TotalExp = data.TotalExp,
        Stats = TableUtil.Copy(data.Stats, true),
        GoldVault = data.GoldVault or 0,
        Members = TableUtil.Copy(data.Members, true),
        Announcements = TableUtil.Copy(data.Announcements or {}, true),
        PurchasedProducts = TableUtil.Copy(data.PurchasedProducts or {}, true),
        ExtraMemberSlots = data.ExtraMemberSlots or 0,
        Version = tonumber(data.Version) or 0
    }
end

function GuildClass.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    setmetatable(self :: any, nil)
    table.clear(self :: any)
end

return GuildClass
