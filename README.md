# REAPER bridge for AI assistants

This lets an AI coding assistant (Claude Code, Codex, or any assistant that can read and write files in a folder) see and edit the project you have open in REAPER. You tell the assistant what you want in plain English, and it sends small scripts to REAPER. It works with any project. You don't need an MCP server or any Python setup.

## How it works

`reaper_bridge.lua` runs inside REAPER as a background ReaScript. About three times a second it checks `bridge/inbox/` for a Lua command file. When one appears, it runs the command against the project in the active tab — inside a single undo step if the command changes anything — and writes a report to `bridge/outbox/`. A `bridge/alive.txt` file, rewritten every few seconds, shows the bridge is running and names the active project.

Every command must name the project it is meant for (`-- project: My Song.rpp`). If a different project tab is active, the command is refused. That one rule prevents most accidents.

## Why not MCP?

REAPER MCP servers exist, and they're a fine approach. This bridge makes a different trade:

**Advantages**

- **Nothing to install except one script.** You load a single Lua file into REAPER. There's no Python, no Node, no packages, no server process to keep running, and no network ports — fewer things to break, and REAPER updates are unlikely to disturb it.
- **No assistant configuration, and it works with any assistant.** MCP servers have to be registered in each assistant's settings, in a format that differs between Claude Code, Codex and others. Any assistant that can read and write files in a folder can use the bridge, whatever its MCP support.
- **It can do anything REAPER's scripting can do.** An MCP server only offers the tools its author built, such as "add track" or "set volume". The bridge runs ordinary REAPER Lua, so anything ReaScript can do, the assistant can do — within the limits of a script running on REAPER's main thread: no dialogs, no waiting for input.
- **It refuses to edit a differently-named project.** Every command names its target project, and it's refused if a different project tab is active.
- **Every change is one undo step; read-only commands leave no trace.** Changes show up in *Edit → Undo* labelled "AI: …", and a command that fails partway through is rolled back automatically. Read-only commands add no undo step and don't mark the project as changed.
- **Everything is visible.** Commands and reports are plain text files in a folder. You can read exactly what was sent and what happened, which makes problems easier to sort out.
- **The bridge itself adds no account, key or network dependency**, and it's about 140 lines — small enough to read the whole thing and check it yourself.

**Trade-offs**

- **It runs any code it's given**, with full access to REAPER and your files. An MCP server limited to fixed tools can do less damage. Only use the bridge with assistants you trust, and keep its folder private.
- **The assistant has to write REAPER Lua.** A good assistant does this well, but a weaker one might handle a ready-made "set volume" tool better than raw scripting.
- **It isn't built in.** Assistants won't know about the bridge unless they're pointed to AGENTS.md. An installed MCP server announces its tools to the assistant automatically.
- **It's slower to respond.** Each command takes a fraction of a second, because the bridge checks for new commands about three times a second. That's fine for editing, but not for real-time control.
- **It's only been tested on Windows** so far.

## Requirements

- REAPER 6 or later.
- The free SWS extension, only if you want the bridge to start automatically with REAPER.
- Tested on Windows. `send.sh` for macOS/Linux is included but not yet tested there; reports welcome.

## Set it up (once)

1. Put this folder somewhere permanent, such as Documents. It creates its `bridge/` working folder beside itself, so don't put it somewhere other people can write to, such as a shared cloud folder.
2. In REAPER, open **Actions > Show action list**.
3. Click **New action > Load ReaScript...** and pick `reaper_bridge.lua` from this folder.
4. With it selected in the list, click **Run**. No window opens. A file called `bridge/alive.txt` appears in this folder, which means it's running.

After you restart REAPER, open the action list and run it again. To have it start automatically (needs the free SWS extension): in the action list, right-click the script and choose **Copy selected action command ID**, then go to **Extensions > Startup actions > Set global startup action** and paste the command ID in.

To stop it, run the action again. If REAPER asks, choose **Terminate instances**.

## First test

1. Make a copy of a REAPER project to practise on, and open the copy. It has to have been saved at least once.
2. Open this folder in your AI assistant.
3. Paste this:

> Read AGENTS.md and README.md, then check that the REAPER bridge is running. List the tracks in my open project without changing anything. Explain each step simply, because I'm new to this.

If the assistant lists your tracks, it works. Next, try:

> Add an empty track called "Bridge test" to my open project. Don't save the project.

The track should appear in REAPER. Click in REAPER and press **Ctrl+Z** to take it away again.

## Things you can ask for

- "Tell me what's on each track and which effects it uses."
- "Colour the drum tracks blue and the vocal tracks orange."
- "Add markers for the verse at bar 5 and the chorus at bar 13."
- "Set up a vocal track with EQ and compression, and explain each setting."

The assistant can't hear your music. Let your ears decide whether a change is good.

## Sending commands by hand

Assistants normally use the helper scripts, but you can send a command file yourself:

- Windows: `powershell -ExecutionPolicy Bypass -File send.ps1 commands\mycommand.lua`
- macOS / Linux: `./send.sh commands/mycommand.lua`

Both check the bridge is alive, deliver the command, wait for the report, and print it. Example commands are in `examples/`.

## Staying safe

- **Keep a copy of any project you care about** before asking for changes.
- Most changes can be undone with **Edit > Undo**. They show up there as "AI: ...". Changes to files on your computer can't be undone that way.
- Tell the assistant not to save until you've listened.
- The bridge runs whatever code is put in its `bridge/inbox` folder, and that code can reach your files. Only use it with an assistant you trust, and don't put this folder somewhere other people can write to, such as a shared cloud folder.

## If it doesn't work

- **"Bridge is not running" or "not answering":** check that REAPER is open, then run the action again.
- **"REFUSED":** the command was meant for a different project. Click the right project tab in REAPER and ask the assistant to check the name again.
- **The assistant can't write to the folder:** make sure this folder is the one you opened in the assistant, and approve the write if it asks.
- **Anything else:** paste the message into the assistant and ask what it means.

## Licence

MIT. See `LICENSE`.
