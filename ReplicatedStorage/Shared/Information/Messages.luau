local Messages = {
    EarlyAccessLocked = "Early Access isn't open yet!",
    EarlyAccessPlusLocked = "Early Access+ isn't open yet!",
    NoEarlyAccess = "You don't have Early Access unlocked!",
    NoEarlyAccessPlus = "You don't have Early Access+ unlocked!"
}

function Messages.FormatMessage(message: string)
    return Messages[message] or message
end

return Messages
