local collectionService = game:GetService("CollectionService")
local runService = game:GetService("RunService")

local propertyList = {
    "Parent",
    "Enabled",
    "DepthMode",
    "FillColor",
    "FillTransparency",
    "OutlineColor",
    "OutlineTransparency",
    "Adornee",
    "Name"
}

local function isHighlight(obj): boolean
    local success, result = pcall(function()
        return obj:IsA("Highlight")
    end)

    return success and result or false
end

local function makeFakeHightlight(highlight: Highlight)
    local fakeHighlight = Instance.new("Configuration", highlight.Parent)
    fakeHighlight.Name = highlight.Name
    fakeHighlight:AddTag("FakeHighlight")

    for _, property in propertyList do
        local value = highlight[property]

        if typeof(value) == "Instance" then
            local objValue = Instance.new("ObjectValue", fakeHighlight)
            objValue.Name = property
            objValue.Value = value
        else
            fakeHighlight:SetAttribute(property, value)
        end
    end

    highlight:Destroy()
    return fakeHighlight
end

local function getProperties(fakeHighlight: Configuration): {}
    local props = fakeHighlight:GetAttributes()
    for _, objValue in fakeHighlight:GetChildren() do
        props[objValue.Name] = objValue.Value
    end
    return props
end

local Constructor = {}

function Constructor.Listener(): RBXScriptConnection
    local connection = collectionService:GetInstanceAddedSignal("FakeHighlight"):Connect(function(
        fakeHighlight: Configuration
    )
        if runService:IsServer() and not fakeHighlight:IsDescendantOf(game.Workspace) then
            return
        end

        if runService:IsClient() then
            if
                not fakeHighlight:IsDescendantOf(game.Workspace)
                and not fakeHighlight:IsDescendantOf(game.Workspace.CurrentCamera)
            then
                return
            end
        end

        if fakeHighlight:HasTag("Processed") then
            return
        end
        fakeHighlight:AddTag("Processed")

        local properties = getProperties(fakeHighlight)
        local highlight = Instance.new("Highlight")

        for propertyName, propertyValue in properties do
            local success, result = pcall(function()
                highlight[propertyName] = propertyValue
            end)

            if not success then
                warn(result)
            end
        end

        fakeHighlight:Destroy()
    end)

    return connection
end

return Constructor
