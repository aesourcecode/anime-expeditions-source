local function escapePattern(str: string): string
    return str:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
end

return function(str: string, pattern: string, ...): string
    local escapedPattern = escapePattern(pattern)
    return string.gsub(str, `([%%%+]?)(%s*){escapedPattern}([%%%+sx]?)`, ...)
end
