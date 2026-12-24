-- REAPER bridge: lets an AI assistant (Claude Code, Codex, or any assistant that can write files)
-- edit the project that is OPEN in REAPER, without closing REAPER. Works with any project.
--
-- Load once: Actions > Show action list > New action > Load ReaScript... > pick this file > Run.
-- Start it automatically (needs the free SWS extension): in the action list, right-click this
--   script, choose "Copy selected action command ID", then Extensions > Startup actions >
--   Set global startup action... and paste the command ID. Stop it: run the action again and
--   choose "Terminate instances".
--
-- How it works: the assistant writes a Lua file to bridge/inbox/<id>.lua. About 3 times a second this
-- script looks there, runs the file inside one undo step ("AI: ..." in Edit > Undo history) and
-- writes what happened to bridge/outbox/<id>.txt. bridge/alive.txt shows that the bridge is running.
--
-- Command file header lines:
--   -- project: My Song.rpp                  required: refuse unless this is the project in the active tab
--   -- undo: Add lyrics                      required for any command that CHANGES the project: wraps it in
--                                           one undo step ("AI: Add lyrics" in Edit > Undo) and rolls it
--                                           back if it fails. Without it the command must only read.
-- Inside a command: log(...), track(name) -> track or nil, at(bar, beat) -> project time in seconds,
--   save() -> saves the project like Ctrl+S, PROJECT (file name of the active project).
-- If a command fails, its changes are undone and the error is reported.

local SRC = debug.getinfo(1, "S").source:sub(2)
local DIR = SRC:match("^(.*)[/\\]") .. "/bridge/"
local INBOX, OUTBOX = DIR .. "inbox/", DIR .. "outbox/"
reaper.RecursiveCreateDirectory(INBOX, 0)
reaper.RecursiveCreateDirectory(OUTBOX, 0)

local function write(path, text)
  local tmp = path .. ".tmp"
  local f = io.open(tmp, "w")
  if not f then return end
  f:write(text); f:close()
  os.remove(path)
  os.rename(tmp, path)
end

local function active_project()
  local proj, path = reaper.EnumProjects(-1)
  return proj, path, (path ~= "" and path:match("[^/\\]+$") or "(unsaved project)")
end

local function run(id, code)
  local out, t0 = {}, reaper.time_precise()
  local function log(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring(select(i, ...)) end
    out[#out + 1] = table.concat(parts, " ")
  end
  local proj, path, pname = active_project()
  local want = code:match("^%s*%-%-%s*project:%s*([^\r\n]-)%s*[\r\n]") or code:match("[\r\n]%s*%-%-%s*project:%s*([^\r\n]-)%s*[\r\n]")
  local undo = "AI: " .. (code:match("%-%-%s*undo:%s*([^\r\n]-)%s*[\r\n]") or id) .. " [" .. id .. "]"
  local header = "id: " .. id .. "\nactive project: " .. path .. "\n"

  if not want then
    return header .. "status: REFUSED (no '-- project:' line)\n"
  end
  if want:lower() ~= pname:lower() then
    return header .. "status: REFUSED (command is for " .. want .. ", active tab is " .. pname .. ")\n"
  end

  local want_save = false
  local env = setmetatable({
    log = log,
    PROJECT = pname,
    track = function(name)
      for i = 0, reaper.CountTracks(proj) - 1 do
        local tr = reaper.GetTrack(proj, i)
        local _, n = reaper.GetTrackName(tr)
        if n == name then return tr end
      end
    end,
    at = function(bar, beat) return reaper.TimeMap2_beatsToTime(proj, (beat or 1) - 1, bar - 1) end,
    save = function() want_save = true end,     -- saved after the undo step closes, so it stays clean
  }, { __index = _G })

  local fn, err = load(code, "=" .. id, "t", env)
  if not fn then return header .. "status: ERROR (does not compile)\n" .. err .. "\n" end

  -- Only commands with an "-- undo:" line get an undo step (closing one always marks the project modified).
  -- Commands without it are read-only and leave the undo history and the modified flag alone.
  local modifies = code:match("%-%-%s*undo:") ~= nil
  if modifies then reaper.Undo_BeginBlock2(proj) end
  reaper.PreventUIRefresh(1)
  local ok, perr = xpcall(fn, debug.traceback)
  reaper.PreventUIRefresh(-1)
  if modifies then
    reaper.Undo_EndBlock2(proj, undo, -1)
    if not ok and reaper.Undo_CanUndo2(proj) == undo then
      reaper.Undo_DoUndo2(proj)
      log("(changes undone)")
    end
  end
  reaper.TrackList_AdjustWindows(false)
  reaper.UpdateArrange()
  if ok and want_save then
    reaper.Main_SaveProject(proj, false)
    log("(project saved)")
  end
  log(modifies and "(undo step: " .. undo .. ")" or "(read-only: no undo step)")

  return header .. "status: " .. (ok and "OK" or "ERROR") .. string.format(" (%.0f ms)", (reaper.time_precise() - t0) * 1000)
      .. "\nproject dirty: " .. reaper.IsProjectDirty(proj) .. "\n"
      .. (ok and "" or (perr .. "\n")) .. "--- log ---\n" .. table.concat(out, "\n") .. "\n"
end

local last_poll, last_alive = 0, 0
local function loop()
  local now = reaper.time_precise()
  if now - last_poll > 0.3 then
    last_poll = now
    reaper.EnumerateFiles(INBOX, -1)           -- drop REAPER's cached directory listing
    local name = reaper.EnumerateFiles(INBOX, 0)
    local i = 0
    while name do
      if name:match("%.lua$") then
        local id = name:gsub("%.lua$", "")
        local f = io.open(INBOX .. name, "r")
        local code = f and f:read("a") or ""
        if f then f:close() end
        os.remove(INBOX .. name)                 -- never run the same file twice
        write(OUTBOX .. id .. ".txt", run(id, code))
        break                                     -- one command per tick
      end
      i = i + 1
      name = reaper.EnumerateFiles(INBOX, i)
    end
  end
  if now - last_alive > 5 then
    last_alive = now
    local _, path = active_project()
    write(DIR .. "alive.txt", "running " .. os.date("%Y-%m-%d %H:%M:%S") .. "\nactive project: " .. path .. "\n")
  end
  reaper.defer(loop)
end

if reaper.set_action_options then reaper.set_action_options(1 | 4) end   -- re-run = terminate; toolbar button lit
reaper.atexit(function()
  write(DIR .. "alive.txt", "stopped " .. os.date("%Y-%m-%d %H:%M:%S") .. "\n")
  if reaper.set_action_options then reaper.set_action_options(8) end
end)
loop()
