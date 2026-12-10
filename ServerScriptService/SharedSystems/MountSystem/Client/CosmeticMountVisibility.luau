local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

-- Hiding another player's cosmetic never changes their actual riding state.
return function(player: Player, mountId: string)
    if player == Players.LocalPlayer then
        return function() end
    end

    local maid = Maid.new()
    local enabled = true
    local hidden = {}
    local mount

    local function restore(instance)
        local original = hidden[instance]
        if not original then
            return
        end
        hidden[instance] = nil
        original.Connection:Disconnect()
        local current = instance[original.Property]
        instance[original.Property] = if current == original.HiddenValue then original.Value else current
    end

    local function update(instance)
        local property
        if instance:IsA("BasePart") then
            property = "LocalTransparencyModifier"
        elseif
            instance:IsA("ParticleEmitter")
            or instance:IsA("Beam")
            or instance:IsA("Trail")
            or instance:IsA("Light")
        then
            property = "Enabled"
        else
            return
        end

        if enabled then
            restore(instance)
        elseif not hidden[instance] then
            local entry = {
                Property = property,
                Value = instance[property],
                HiddenValue = if property == "LocalTransparencyModifier" then 1 else false
            }
            hidden[instance] = entry
            entry.Connection = instance:GetPropertyChangedSignal(property):Connect(function()
                if hidden[instance] ~= entry then
                    return
                end
                local current = instance[property]
                if current ~= entry.HiddenValue then
                    entry.Value = current
                    instance[property] = entry.HiddenValue
                end
            end)
            instance[property] = entry.HiddenValue
        end
    end

    local function refresh()
        if mount then
            for _, instance in mount:GetDescendants() do
                update(instance)
            end
        end
    end

    local function attach(instance)
        if mount or instance.Name ~= "Mount_" .. mountId then
            return
        end
        mount = instance
        maid:GiveTask(mount.DescendantAdded:Connect(update))
        maid:GiveTask(mount.DescendantRemoving:Connect(restore))
        refresh()
    end

    local character = player.Character
    if character then
        maid:GiveTask(character.ChildAdded:Connect(attach))
        for _, child in character:GetChildren() do
            attach(child)
        end
    end
    maid:GiveTask(Nodes.BIND_SETTING:InvokeSelf("OtherCosmeticEnabled", function(value)
        enabled = value
        refresh()
    end))

    return function()
        maid:Destroy()
        for instance in hidden do
            restore(instance)
        end
        mount = nil
    end
end
