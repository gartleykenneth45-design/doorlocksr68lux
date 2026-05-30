Config = {}

-- Discord role names or IDs required to unlock doors.
-- If you use a permissions resource such as discord_perms, it will try to check this first.
Config.RequiredDiscordRoles = {
    "Door Access"
}

-- Toggle keybind for door lock/unlock.
Config.Keybind = "E"

-- Maximum distance from the player to the door when pressing the key.
Config.MaxDoorDistance = 3.5

-- Cooldown in milliseconds between door toggle attempts.
Config.DoorToggleCooldown = 1000

-- Notification display prefix for the door lock script.
Config.NotificationPrefix = "[Door Lock] "

-- Enable debug output in the client console if you need to troubleshoot.
Config.Debug = false
