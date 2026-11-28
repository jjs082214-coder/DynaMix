# DynaMix Godot Foundation

This directory is a Godot 4 project shell, not a compiled or production multiplayer client.

## Not yet implemented

- Luau GDExtension compile and `luau` runtime binding
- R6 character controller, animation, sounds, and stud brick tools
- Compact `.dmx` serializer and validator
- Supabase Realtime/WebRTC matchmaking
- ENet over WebRTC data channels and host migration
- P2P content transfer and hash verification
- Headless server export

## Prerequisites

- Godot 4.3 or newer
- A matching C/C++ toolchain for a future Luau GDExtension
- Luau source or packages from a separately reviewed build

Open `godot/project.godot` in the Godot editor. Release exports require a configured export preset and must be added by maintainers.
