local Keywords = {}
Keywords.Keywords = {}

function Keywords:GetDisplayName(keyword: string): string
    local info = Keywords.Keywords[keyword]
    if not info then
        return keyword
    end
    return info.DisplayName
end

function Keywords:IsType(keyword: string, checkType: string): boolean
    local info = Keywords.Keywords[keyword]
    if not info then
        return false
    end
    return info.Type == checkType
end

return Keywords
