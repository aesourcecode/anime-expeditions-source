return function(input: number): string
    if input >= 3600 then
        return string.format("%02i:%02i:%02i", input / 3600, input / 60 % 60, input % 60)
    else
        return string.format("%02i:%02i", input / 60 % 60, input % 60)
    end
end
