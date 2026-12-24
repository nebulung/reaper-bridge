-- project: My Song.rpp
-- undo: Add a test track
-- Adds one empty track at the end. Replace My Song.rpp above with the name of the open project.
local n = reaper.CountTracks(0)
reaper.InsertTrackAtIndex(n, true)
reaper.GetSetMediaTrackInfo_String(reaper.GetTrack(0, n), "P_NAME", "Bridge test", true)
log("added track", n + 1)
