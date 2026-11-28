
-- Restore original MM6, MM7 and MM8 music selection.

function events.GameInitialized2()
if not Music or not Music.Settings then
    return
    end

    Music.Settings.Enabled = true
    Music.Settings.SwitchAtDawnDusk = false
    Music.Settings.AmbientEnabled = false
    Music.Settings.NewTrackOnLoop = true

    -- Original MM6 rotating town soundtrack
    local MM6TownMaps = {
        [146] = true, -- Silver Cove
        [147] = true, -- Bootleg Bay
        [148] = true, -- Castle Ironfist
        [149] = true, -- Eel Infested Waters
        [150] = true, -- Misty Islands
        [151] = true, -- New Sorpigal
    }

    function Music.PickTrack(mapIndex, reason, default)
    if MM6TownMaps[mapIndex] then
        return math.random(37, 39)
        end

        -- Use the underlying default map soundtrack
        local map = Game.MapStats[mapIndex]

        if map and map.RedbookTrack > 0 then
            return map.RedbookTrack
            end

            return default
            end
            end
