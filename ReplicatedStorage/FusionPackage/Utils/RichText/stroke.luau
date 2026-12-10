return function(input: string, color: Color3?, transparency: number?, thickness: number?, joins: Enum.LineJoinMode?)
    local colorTag = if color then ` color="#{color:ToHex()}"` else ""
    local transparencyTag = if transparency then ` transparency="{transparency}"` else ""
    local thickness = if thickness then ` thickness="{thickness}"` else ""
    local joinsTag = if joins then ` joins="{joins}"` else ""

    return `<stroke{colorTag}{transparencyTag}{thickness}{joinsTag}>{input}</stroke>`
end
