local PathUtils = {}
local LOG_MESSAGES = true

function PathUtils:Log(message: string?)
    if not LOG_MESSAGES then
        return
    end
    warn(`[PathUtils]: {message}`)
end

function PathUtils:LogTraceback(message: string?, ...)
    if not LOG_MESSAGES then
        return
    end
    warn(`[PathUtils]: {message}\n{debug.traceback()}`)
end

function PathUtils:ConvertNodesToPath(folder: Folder): { Vector3 }
    local output = {}
    for _, node in folder:GetDescendants() do
        local nodeIndex = tonumber(node.Name)

        if not nodeIndex then
            self:Log(`Can't convert {node} to number`)
            return
        end
        if output[nodeIndex] then
            self:Log(`Duplicate node found {nodeIndex}!`)
        end
        output[nodeIndex] = node.Position
    end

    return output
end

return PathUtils
