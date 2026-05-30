# FiveM Door Lock Script

## Overview
A lightweight FiveM resource for locking and unlocking doors using the `E` key. Permissions are tied to Discord roles, and it can work with doors defined in ymaps if they are part of the door system.

## Installation
1. Copy the `Door-lockscript` folder into your server's `resources` directory.
2. Add this line to your `server.cfg`:
   ```ini
   ensure Door-lockscript
   ```
3. If you are using `discord_perms`, start it before `Door-lockscript`.

## Configuration
Edit `config.lua`:
- `Config.RequiredDiscordRoles`: Set the Discord role name(s) or IDs that can unlock doors.
- `Config.Keybind`: The key used to toggle the door lock. Default is `E`.
- `Config.MaxDoorDistance`: Maximum distance in front of the player to search for a door.
- `Config.DoorToggleCooldown`: Cooldown in milliseconds between each toggle.

## Discord Role Permissions
This script uses a role check in the server script. It supports these permission flows:

1. `discord_perms` resource `hasRole` export, if available.
2. Ace permission `doorlock.unlock` if you choose to grant it through your role manager.

### Example: Grant access via `discord_perms`
Configure your Discord permission resource so users with the desired role are granted `doorlock.unlock` or so that `hasRole(source, role)` returns true.

### Example: Ace permission setup
In your server config, add:
```ini
add_ace group.admin doorlock.unlock allow
```
Then assign the role or add your users to that Ace group.

## Usage
- Approach a door in-game and look directly at it.
- Press `E` to toggle lock/unlock.
- Only players with the configured Discord role will be able to unlock it.

## Notes
- This works best with doors that are registered in the GTA door system, including many ymap doors.
- If a door is not lockable by the door system, the script may not detect it.
