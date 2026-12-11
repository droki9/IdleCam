# IdleCam

A slow, cinematic camera for **WoW Forever** that shows the world around you while you're AFK.

Go AFK (the game's own timer, or type `/afk`) and the interface fades away. The camera pulls back and slowly circles your character. Prefer just the scenery? In first person, the camera looks out from your character's eyes, so they disappear from the picture. Then the view slowly drifts across the scenery: gentle pans that change every 20 to 30 seconds and a soft rise and fall.

Press any key or click to take over again. Everything comes back as it was, including your camera zoom.

## Install

1. Extract the `IdleCam` folder into `World of Warcraft\_forever_\Interface\AddOns\`.
2. Check the path is `...\Interface\AddOns\IdleCam\IdleCam.toc`.
3. Restart WoW or type `/reload`.

## Using it

- It starts by itself when you go AFK, and stops when you come back.
- The **camera button on the minimap** opens the settings window. Right-click it to start the camera, drag it to move it.
- `/idlecam` (or `/icam`) starts and stops it by hand.
- Drag with the left mouse button to look around; it keeps running.
- Any key or mouse click stops it, and so does coming back from AFK. **Print Screen** still takes screenshots without stopping, so you can take screenshots with no interface in the way.
- It stops at once if you enter combat, start moving, die or see a loading screen.
- **On a flight path** it keeps running: start it after take-off and watch the land pass beneath you.
- `/idlecam pov` switches between third person (the normal view) and first person. It applies from the next start. Indoors, walls can push the third-person camera in close.
- `/idlecam afk` switches the AFK start off and on.

## Commands

| Command | What it does |
|---|---|
| `/idlecam` | Start or stop |
| `/idlecam afk` | Start by itself when you go AFK (on at first) |
| `/idlecam autocancel` | Switch WoW's own Auto Cancel Away Mode option (keep it on) |
| `/idlecam pov` | Switch between third person (normal) and first person |
| `/idlecam speed <0.25-3>` | How fast the camera pans (1 is normal) |
| `/idlecam ui` | Hide the interface while it runs |
| `/idlecam settings` | Open the settings window |
| `/idlecam minimap` | Show or hide the minimap button |
| `/idlecam intro` | Show the welcome window the next time you log in (closing it turns this off) |
| `/idlecam loginhelp` | The tip in chat when you log in |
| `/idlecam dev` | Developer mode, for bug reports |
| `/idlecam help` | All commands in chat |

## What it changes

Nothing permanent, unless you change WoW's Auto Cancel Away Mode option from IdleCam's settings. While it runs, the "Adjust camera" option is set to Never, so the game doesn't swing the view back behind your character. It's put back when IdleCam stops, or at the next login if the game closed mid-run. Your camera zoom is put back too.

## Known issues

- If the camera only starts once, turn on **Auto Cancel Away Mode** in IdleCam's settings ("Auto cancel AFK when you move") or WoW's Controls options. It's on by default. Without it, WoW keeps you marked AFK after you come back.
- Other players' and NPCs' names and nameplates still show if you have them switched on.
