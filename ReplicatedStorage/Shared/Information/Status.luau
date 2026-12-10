local RunService = game:GetService("RunService")

type StatusEntry = {
    Duration: number,
    Folder: Folder,
    Start: number,
    _Connection: RBXScriptConnection
}

const Debris: { [Model]: { [string]: StatusEntry } } = {}

local Status = {}

-- // Easy checking functions
function Status:CanAttack(Character: Model)
    return self:Check(Character, { "Dashing", "Attacking", "Stun", "NoAttack", "Sliding", "Blocking", "ClientAttack" })
end

function Status:CanDash(Character: Model)
    return self:Check(Character, {
        "Dashing",
        "DashingCooldown",
        "Attacking",
        "Stun",
        "NoAttack",
        "Sliding",
        "Blocking",
        "ClientAttack"
    })
end

function Status:CanBlock(Character: Model)
    return self:Check(Character, { "Dashing", "Attacking", "Stun", "NoAttack", "Sliding", "Blocking", "ClientAttack" })
end

function Status:CanSlide(Character: Model)
    return self:Check(Character, { "Dashing", "Attacking", "Stun", "NoAttack", "Sliding", "Blocking", "ClientAttack" })
end

-- // Handling actual status effects to characters

function Status:Listen(Character: Model, _Function)
    local childAdded = Character.ChildAdded:Connect(function(child)
        if not child:IsA("Folder") then
            return
        end
        _Function("Added", child)
    end)
    local childRemoved = Character.ChildRemoved:Connect(function(child)
        if not child:IsA("Folder") then
            return
        end
        _Function("Removed", child)
    end)

    return {
        Destroy = function()
            childAdded:Disconnect()
            childRemoved:Disconnect()
        end
    }
end

type StatusProperties = {
    Attributes: { [string]: unknown }?,
    Duration: number?
}

function Status:Add(Character: Model, Status: string, Properties: StatusProperties?)
    Properties = Properties or {}

    if not Character then
        return
    end

    const entries = Debris[Character] or {}
    const duration = Properties.Duration
    const existing = entries[Status]
    if existing and existing.Folder.Parent ~= Character then
        -- The folder was removed outside this module, so its timer can only leak.
        existing._Connection:Disconnect()
        entries[Status] = nil
        if next(entries) == nil then
            Debris[Character] = nil
        end
    elseif duration and existing then
        existing.Duration += duration
        if Properties.Attributes then
            for attribute, value in Properties.Attributes do
                existing.Folder:SetAttribute(attribute, value)
            end
        end
        return existing.Folder
    end

    local folder = Instance.new("Folder")
    folder.Name = Status

    if Properties.Attributes then
        for attribute, value in Properties.Attributes do
            folder:SetAttribute(attribute, value)
        end
    end

    folder.Parent = Character

    if not duration then
        return
    end

    Debris[Character] = entries
    entries[Status] = {
        Duration = duration,
        Folder = folder,
        Start = os.clock(),
        _Connection = RunService.Heartbeat:Connect(function()
            const entry = entries[Status]
            if entry.Folder.Parent == Character and (os.clock() - entry.Start) < entry.Duration then
                return
            end
            self:Remove(Character, Status)
        end)
    }
    return folder
end

function Status:Remove(Character: Model, Status: string)
    if not Character then
        return
    end
    -- Clear the timer even when the folder is already gone, so it cannot leak.
    const entries = Debris[Character]
    const entry = if entries then entries[Status] else nil
    if entry then
        entry._Connection:Disconnect()
        entries[Status] = nil
        if next(entries) == nil then
            Debris[Character] = nil
        end
    end
    const folder = if entry then entry.Folder else Character:FindFirstChild(Status)
    if folder and folder.Parent == Character then
        folder:Destroy()
    end
end

function Status:Check(Character: Model, Statuses: { string })
    if not Character then
        return
    end
    if not Character:FindFirstChild("Humanoid") then
        return
    end
    if Character.Humanoid.Health <= 0 then
        return
    end

    for _, status in Statuses do
        if Character:FindFirstChild(status) then
            return
        end
    end
    return true
end

function Status:Get(Character: Model, Status: string)
    if not Character or not Character:FindFirstChild(Status) then
        return
    end
    return Character[Status]
end

return Status
