local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Ties a unit to a host unit. While attached:
    - the host carries Tag
    - the attached unit walks with the host when the host walks, and snaps when the host teleports
    - the attached unit is destroyed with the host
    - if the host is replaced (UnitPlacementUtils:ReplaceUnit), the attached unit moves onto the replacement
]]

export type AttachParams = {
    Tag: string?,
    -- Attached unit's CFrame relative to the host
    Offset: CFrame,
    -- Where the attached unit goes next to a replacement host; nil destroys it. Without
    -- this, Offset is reused
    FindPlacement: ((newHost: UnitClass.Class) -> CFrame?)?,
    -- Runs after the attached unit has moved onto a replacement host
    OnHostChanged: ((newHost: UnitClass.Class) -> ())?
}

local UnitAttachments = {}

local Attachment = {}
Attachment.__index = Attachment

export type Attachment = typeof(setmetatable(
    {} :: {
        Unit: UnitClass.Class,
        Host: UnitClass.Class?,
        Params: AttachParams,
        Offset: CFrame,
        HostMaid: Maid.Class
    },
    Attachment
))

-- Attachments currently bound to each host
local attachmentsByHost: { [UnitClass.Class]: { [Attachment]: true } } = setmetatable({}, { __mode = "k" }) :: any

local function isAlive(unit: UnitClass.Class?): boolean
    return unit ~= nil and next(unit) ~= nil and not unit.IsDestroying
end

function Attachment._bind(self: Attachment, host: UnitClass.Class)
    self.Host = host

    local hosted = attachmentsByHost[host]
    if not hosted then
        hosted = {}
        attachmentsByHost[host] = hosted
    end
    hosted[self] = true

    local tag = self.Params.Tag
    if tag then
        host:AddTag(tag)
    end

    local hostMaid = self.HostMaid
    hostMaid:Add(function()
        hosted[self] = nil
        if tag and isAlive(host) then
            host:RemoveTag(tag)
        end
    end)

    hostMaid:Add(host.Destroying:Once(function()
        if isAlive(self.Unit) then
            self.Unit:Destroy()
        end
    end))

    hostMaid:Add(host.CFrameChanged:Connect(function(_newCFrame, _forcePlace, _speed, ...)
        local unit = self.Unit
        if not isAlive(unit) or not isAlive(host) then
            return
        end

        unit:StopAttack()
        local destination = host:GetCFrame() * self.Offset
        local hostSpeed = host.PendingWalkSpeed
        if hostSpeed ~= nil then
            local unitMultiplier = unit:GetMoveSpeedMultiplier()
            local followSpeed = hostSpeed
            if unitMultiplier > 0 then
                followSpeed = hostSpeed * host:GetMoveSpeedMultiplier() / unitMultiplier
            end
            unit:MoveToCFrame(destination, followSpeed, true, ...)
        else
            unit:SetCFrame(destination, true)
        end
    end))
end

function Attachment._unbind(self: Attachment)
    self.HostMaid:DoCleaning()
    self.Host = nil
end

-- Moves onto newHost, whose Tag was already reserved by BeginHandover
function Attachment._moveTo(self: Attachment, newHost: UnitClass.Class)
    local unit = self.Unit
    local tag = self.Params.Tag

    local placement = nil
    if isAlive(unit) and isAlive(newHost) then
        local findPlacement = self.Params.FindPlacement
        placement = if findPlacement then findPlacement(newHost) else newHost:GetCFrame() * self.Offset
    end

    if not placement then
        if tag and isAlive(newHost) then
            newHost:RemoveTag(tag)
        end
        if isAlive(unit) then
            unit:Destroy()
        end
        return
    end

    self.Offset = newHost:GetCFrame():ToObjectSpace(placement)
    unit:StopAttack()
    unit:SetCFrame(placement, true)
    self:_bind(newHost)

    local onHostChanged = self.Params.OnHostChanged
    if onHostChanged then
        onHostChanged(newHost)
    end
end

function Attachment.GetHost(self: Attachment): UnitClass.Class?
    return self.Host
end

function Attachment.Detach(self: Attachment)
    self:_unbind()
end

function UnitAttachments:Attach(unit: UnitClass.Class, host: UnitClass.Class, params: AttachParams): Attachment
    local attachment = setmetatable({
        Unit = unit,
        Host = nil,
        Params = params,
        Offset = params.Offset,
        HostMaid = Maid.new()
    }, Attachment) :: Attachment

    attachment:_bind(host)
    unit.Maid:Add(function()
        attachment:Detach()
    end)

    return attachment
end

-- Called by UnitPlacementUtils:ReplaceUnit before oldHost is destroyed: releases every
-- attachment from oldHost so they survive it, and reserves their tags on newHost so
-- placement listeners treat newHost as taken. The returned function moves them onto
-- newHost once it's in the game.
function UnitAttachments:BeginHandover(oldHost: UnitClass.Class, newHost: UnitClass.Class): () -> ()
    local moving = {}
    for attachment in attachmentsByHost[oldHost] or {} do
        table.insert(moving, attachment)
    end

    for _, attachment in moving do
        attachment:_unbind()

        local tag = attachment.Params.Tag
        if tag then
            newHost:AddTag(tag)
        end
    end

    return function()
        for _, attachment in moving do
            attachment:_moveTo(newHost)
        end
    end
end

return UnitAttachments
