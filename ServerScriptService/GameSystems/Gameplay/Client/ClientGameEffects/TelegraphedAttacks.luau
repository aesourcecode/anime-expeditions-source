local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Geometry = require(ReplicatedStorage.Shared.AttackGeometry)
local Maid = require("@packages/Maid")
local Renderer = require(ReplicatedStorage.Shared.AttackTelegraph)

-- Render server-owned shapes; encounter adapters own animation and special effects.
return function(replica)
    local maid = Maid.new()
    local views = {}
    local root = Instance.new("Folder")
    root.Name = "TelegraphedAttacks_" .. tostring(replica.Id)
    root.Parent = workspace

    -- Functions
    local function clear()
        for id, view in views do
            view:Destroy()
            views[id] = nil
        end
    end

    local function update()
        if not replica.Data or replica.Data.Active ~= true then
            clear()
            return
        end

        local now = Geometry.ClockTime(replica.Data.TelegraphClock, workspace:GetServerTimeNow())
        if not now then
            clear()
            return
        end

        local attacks = replica.Data.TelegraphedAttacks or {}
        for id, view in views do
            if not attacks[id] or now > attacks[id].EndTime + 1 then
                view:Destroy()
                views[id] = nil
            end
        end

        for id, data in attacks do
            if now > data.EndTime + 1 then
                continue
            end

            local view = views[id]
            if not view then
                view = Renderer.new(data, root)
                views[id] = view
            end
            view:SetData(data)
            view:Update(now)
        end
    end

    -- Connections
    maid:Add(root)
    maid:Add(clear)
    maid:Add(RunService.RenderStepped:Connect(update))
    replica.Maid:Add(maid)
end
