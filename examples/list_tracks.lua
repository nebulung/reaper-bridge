-- project: My Song.rpp
-- Read-only: lists the tracks. Replace My Song.rpp above with the name of the open project.
for i = 0, reaper.CountTracks(0) - 1 do
  local tr = reaper.GetTrack(0, i)
  local _, name = reaper.GetTrackName(tr)
  log(i + 1, name)
end
log(reaper.CountTracks(0), "track(s)")
