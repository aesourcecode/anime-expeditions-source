local function isValidDragInput(inputObject: InputObject, eventType: ("Began" | "Changed")?)
    local userInputType = inputObject.UserInputType

    if eventType == "Changed" then
        return userInputType == Enum.UserInputType.MouseMovement
            or userInputType == Enum.UserInputType.Touch
            or userInputType == Enum.UserInputType.Gamepad1
    end

    return userInputType == Enum.UserInputType.MouseButton1
        or userInputType == Enum.UserInputType.MouseButton2
        or userInputType == Enum.UserInputType.Touch
        or (userInputType == Enum.UserInputType.Gamepad1 and inputObject.KeyCode == Enum.KeyCode.ButtonA)
end
return isValidDragInput
