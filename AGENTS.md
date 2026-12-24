# Instructions for the AI assistant

This folder connects you to the project open in REAPER on this computer. The user may be new to both REAPER and AI: use plain language and say where things are in REAPER's menus.

## How it works

`reaper_bridge.lua` runs inside REAPER. You put a Lua file in `bridge/inbox/`; it runs it against the project in the active tab and writes a report to `bridge/outbox/<same name>.txt`. Use this, not an MCP server.

## Sending a command

1. Read `bridge/alive.txt`. It must start with `running` and be under 15 seconds old (it's rewritten about every 5 seconds). Its second line gives the active project. If it's missing, stopped or old, ask the user to run `reaper_bridge.lua` from REAPER's action list.
2. Write the command to a `.lua` file in `commands/` in this folder (create it if needed). Templates are in `examples/`; copy them and put in the real project name.
3. Send it from this folder and read the report:
   - Windows: `powershell -ExecutionPolicy Bypass -File send.ps1 commands\mycommand.lua`
   - macOS / Linux: `./send.sh commands/mycommand.lua`

A report says `status: OK`, `ERROR` or `REFUSED`, followed by the log. Don't say something worked without a report that says `OK`. After "no answer", check the project before sending a change again: it may have run late.

## Command format

```lua
-- project: My Song.rpp
-- undo: Add a test track
log("hello from", PROJECT)
```

- `-- project:` is required: the file name (not the path) of the active project. Put nothing else on that line, because the whole line is taken as the name. If the project is unsaved, ask the user to save it first.
- `-- undo:` is required for every command that changes the project. It makes one undo step, "AI: ...", and rolls it back if the command fails. Leave it out of read-only commands, including in comments.
- Helpers: `log(...)`, `track("name")` (track or nil), `at(bar, beat)` (time in seconds), `save()` (saves the project), `PROJECT`. The whole `reaper.*` API is available.
- Commands run on REAPER's main thread: keep them short, and don't open dialogs, use endless loops or wait for input.

## Rules

- Look before you change: read the tracks, items or effects involved first.
- Make only the changes the user asked for. Their project is open and may have unsaved work.
- Before a large change, suggest they make a copy of the project file.
- Never call `save()`, and never delete, overwrite or move audio or project files, unless the user agrees.
- Don't edit a `.rpp` file directly while REAPER has it open.
- Afterwards, read the result back, say what changed, and say that Edit > Undo reverts it.
- You can't hear the audio. Offer sound settings as starting points and ask the user to listen.
