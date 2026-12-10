--[[
    TypeRegistry — Part-Icles V4
    Copyright (C) 2026 Qwinkle

    Pure data module. Zero dependencies (except TypeData sibling).
    Defines property descriptors, defaults, and generic read/write helpers for all item types.

    All properties stored as attributes on a PartIcleProperties (Configuration) child.
    Enum properties stored by Name (string), read back via Enum[EnumType][Name].
]]

local TypeData = require(script.TypeData)

local TypeRegistry = {}

-- =========================================================
-- CONFIG NAME (branding, easy to spot in Explorer)
-- =========================================================

TypeRegistry.CONFIG_NAME = "PartIcleProperties"

-- =========================================================
-- PROPERTY TYPE CONSTANTS
-- =========================================================

-- Property types: "NumberSequence", "ColorSequence", "NumberRange", "number", "boolean",
-- "string", "Vector2", "Vector3", "enum"

-- =========================================================
-- TYPE DEFINITIONS (from TypeData)
-- =========================================================

TypeRegistry.Types = TypeData.Types

-- =========================================================
-- GENERIC HELPERS
-- =========================================================

-- - Get the type definition for a given instance.
-- - Returns typeDef, typeName or nil, nil if not a transformed Part-Icle.
function TypeRegistry.getTypeFor(item): (any, string?)
    for typeName, typeDef in pairs(TypeRegistry.Types) do
        if typeDef.classCheck(item) then
            return typeDef, typeName
        end
    end
    return nil, nil
end

-- - Get the type name ("Part", "Beam", "PointLight") for a given instance.
function TypeRegistry.getTypeName(item): string?
    local _, name = TypeRegistry.getTypeFor(item)
    return name
end

-- - Find the Configuration child on an item.
function TypeRegistry.getConfig(item)
    return item:FindFirstChild(TypeRegistry.CONFIG_NAME)
end

-- - Get the attribute name for a property (handles attrName overrides like
--   BeamBrightness, PLRange).
-- - Safe if propName doesn't exist in typeDef.properties (returns propName as fallback).
function TypeRegistry.getAttrName(typeDef, propName): string
    local propDef = typeDef.properties[propName]
    if propDef and propDef.attrName then
        return propDef.attrName
    end
    return propName
end

-- - Read a property value from the Configuration (or directly from instance if
--   directAccess).
-- - For enum properties, returns the actual Enum value (not the string).
function TypeRegistry.read(item, propName): any
    local typeDef = TypeRegistry.getTypeFor(item)
    if not typeDef then
        return nil
    end
    local propDef = typeDef.properties[propName]
    if not propDef then
        return nil
    end

    -- Direct access: read from instance property (or attribute if flagged)
    if typeDef.directAccess then
        if propDef.attribute then
            local attrName = propDef.attrName or propName
            local raw = item:GetAttribute(attrName)
            return raw ~= nil and raw or propDef.default
        end
        local ok, val = pcall(function()
            return item[propName]
        end)
        if ok and val ~= nil then
            return val
        end
        return propDef.default
    end

    local config = TypeRegistry.getConfig(item)
    if not config then
        return nil
    end

    local attrName = TypeRegistry.getAttrName(typeDef, propName)
    local raw = config:GetAttribute(attrName)

    if raw == nil then
        return propDef.default
    end

    if propDef.type == "enum" and type(raw) == "string" then
        return Enum[propDef.enumType][raw]
    end

    return raw
end

-- - Write a property value to the Configuration (or directly to instance if
--   directAccess).
-- - For enum properties, stores the Name string (config) or EnumItem (direct).
function TypeRegistry.write(item, propName, value)
    local typeDef = TypeRegistry.getTypeFor(item)
    if not typeDef then
        return
    end
    local propDef = typeDef.properties[propName]
    if not propDef then
        return
    end

    -- Direct access: write to instance property (or attribute if flagged)
    if typeDef.directAccess then
        if propDef.attribute then
            local attrName = propDef.attrName or propName
            item:SetAttribute(attrName, value)
        else
            pcall(function()
                item[propName] = value
            end)
        end
        return
    end

    local config = TypeRegistry.getConfig(item)
    if not config then
        return
    end

    local attrName = TypeRegistry.getAttrName(typeDef, propName)

    if propDef.type == "enum" then
        -- Store enum by Name string
        if typeof(value) == "EnumItem" then
            config:SetAttribute(attrName, value.Name)
        else
            config:SetAttribute(attrName, tostring(value))
        end
    else
        config:SetAttribute(attrName, value)
    end
end

-- - Read all properties into a flat table (like GetData but generic).
function TypeRegistry.readAll(item): { [string]: any }?
    local typeDef = TypeRegistry.getTypeFor(item)
    if not typeDef then
        return nil
    end
    local config = TypeRegistry.getConfig(item)
    if not config then
        return nil
    end

    local data = {}
    for propName, propDef in pairs(typeDef.properties) do
        local attrName = TypeRegistry.getAttrName(typeDef, propName)
        local raw = config:GetAttribute(attrName)
        if raw == nil then
            data[propName] = propDef.default
        elseif propDef.type == "enum" and type(raw) == "string" then
            data[propName] = Enum[propDef.enumType][raw]
        else
            data[propName] = raw
        end
    end
    return data
end

-- - Write default values for all properties of a type to a Configuration.
-- - Used by Transform to stamp initial values.
function TypeRegistry.writeDefaults(config, typeDef)
    for propName, propDef in pairs(typeDef.properties) do
        local attrName = propDef.attrName or propName
        local value = propDef.default
        if propDef.type == "enum" then
            config:SetAttribute(attrName, value.Name)
        else
            config:SetAttribute(attrName, value)
        end
    end
end

-- - Create a new Configuration with all defaults stamped, parent it to item.
function TypeRegistry.createConfig(item, typeDef)
    local config = Instance.new("Configuration")
    config.Name = TypeRegistry.CONFIG_NAME
    TypeRegistry.writeDefaults(config, typeDef)
    config.Parent = item
    return config
end

-- - Check if a property is a graph type (NumberSequence or ColorSequence).
function TypeRegistry.isGraph(propDef): boolean
    return propDef.type == "NumberSequence" or propDef.type == "ColorSequence"
end

-- - Check if a property should be clamped to non-negative values (for Shifter).
function TypeRegistry.isNonNegative(propDef): boolean
    return propDef.nonNegative == true
end

-- - Get property definition for a type+propName combo.
function TypeRegistry.getPropDef(typeName, propName)
    local typeDef = TypeRegistry.Types[typeName]
    if not typeDef then
        return nil
    end
    return typeDef.properties[propName]
end

-- - Get the default value for a property by searching all types.
-- - Returns the default value or nil if not found.
function TypeRegistry.getDefault(propName)
    for _, typeDef in pairs(TypeRegistry.Types) do
        local propDef = typeDef.properties[propName]
        if propDef then
            return propDef.default
        end
    end
    return nil
end

return TypeRegistry
