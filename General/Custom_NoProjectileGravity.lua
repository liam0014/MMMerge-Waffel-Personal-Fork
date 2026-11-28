-- Restore original Merge projectile gravity settings.

local projectiles = {
    [545]   = true, -- Arrow
    [550]   = true, -- Fire Arrow
    [1010]  = true, -- Fire Bolt
    [1050]  = true, -- Fireball
    [3030]  = true, -- Ice Bolt
    [3060]  = true, -- Acid Burst
    [3090]  = true, -- Ice Blast
    [6030]  = true, -- Mind Blast
    [7030]  = true, -- Harm
    [7090]  = true, -- Flying Fist
    [8000]  = true, -- Light Bolt
    [9080]  = true, -- Dragon Breath
    [10030] = true, -- Darkfire Bolt
    [12010] = true  -- Dragon Breath Weapon
}

function events.GameInitialized2()
    for i, obj in Game.ObjListBin do
        if projectiles[obj.Id] then
            obj.NoGravity = true
        end
    end
end
