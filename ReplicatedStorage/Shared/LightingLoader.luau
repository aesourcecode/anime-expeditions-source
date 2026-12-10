local module = {}

module.DefaultPropertyList = {
    Ambient = Color3.fromRGB(0, 0, 0),
    Brightness = 2,
    ColorShift_Bottom = Color3.fromRGB(0, 0, 0),
    ColorShift_Top = Color3.fromRGB(0, 0, 0),
    EnvironmentDiffuseScale = 1,
    EnvironmentSpecularScale = 1,
    OutdoorAmbient = Color3.fromRGB(128, 128, 128),
    ShadowSoftness = 0.2,

    ClockTime = 14,
    GeographicLatitude = 41.733,

    ExposureCompensation = 0,

    FogColor = Color3.fromRGB(192, 192, 192),
    FogEnd = 100000,
    FogStart = 0
}

local function SetProperty(Property: string, Value: any)
    game.Lighting[Property] = Value
end

local function GetProperty(Property: string)
    return game.Lighting[Property]
end

function module.ResetProperties()
    for PropertyName, PropertyValue in module.DefaultPropertyList do
        local success, msg = pcall(SetProperty, PropertyName, PropertyValue)
        if not success then
            warn(`Unable to set property {PropertyName} to {PropertyValue}\n\n{msg}`)
            continue
        end
    end
end

function module.ResetLighting()
    game.Lighting:ClearAllChildren()
    module.ResetProperties()
end

function module.CreateConfiguration(Parent: Object, CustomProperties: {})
    if not CustomProperties then
        CustomProperties = {}
    end

    local NewConfiguration = Instance.new("Configuration")

    for PropertyName, DefaultValue in module.DefaultPropertyList do
        local IsPropertyFound, Property = pcall(GetProperty, PropertyName)
        local ValueToSet = CustomProperties[PropertyName] or (IsPropertyFound and Property)
        NewConfiguration:SetAttribute(PropertyName, ValueToSet)

        if not IsPropertyFound then
            warn(`Unable to get property {PropertyName}, property was set to default\n\n{Property}`)
            continue
        end
    end

    NewConfiguration.Name = "LightingSettings"
    NewConfiguration.Parent = Parent
end

function module.LoadConfiguration(Configuration: Configuration)
    local Properties = Configuration:GetAttributes()
    module.ResetLighting()

    for PropertyName, PropertyValue in Properties do
        local success, msg = pcall(SetProperty, PropertyName, PropertyValue)
        if not success then
            warn(`Unable to set property {PropertyName} to {PropertyValue}\n{msg}`)
            continue
        end
    end

    for _, PostProccessor in pairs(Configuration:GetChildren()) do
        PostProccessor:Clone().Parent = game.Lighting
        PostProccessor:Clone().Parent = game.ReplicatedStorage.Lighting
    end
end

return module
