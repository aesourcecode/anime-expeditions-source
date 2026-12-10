type FontWeight = "Thin" | "ExtraLight" | "Light" | "Regular" | "Medium" | "SemiBold" | "Bold" | "ExtraBold" | "Heavy"

return function(input: string, weight: FontWeight)
    return `<font weight="{weight}">{input}</font>`
end
