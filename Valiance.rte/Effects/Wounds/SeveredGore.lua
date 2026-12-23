-- On heads, arms and legs. Does nothing until they come off, then they trail blood for a while, and splat when they hit the ground.
local Bleeding = require("Effects/Wounds/Bleeding");

local BLEED_TIME = 4000;

function OnDetach(self)
	Bleeding.Start(self);
	self.SeveredTimer = Timer();
end

function OnCollideWithTerrain(self, terrainID)
	if self.SeveredTimer then
		Bleeding.Land(self);
	end
end

function Update(self)
	if not self.SeveredTimer then
		return;
	end
	local vel = Bleeding.Splat(self);
	if vel then
		Bleeding.Burst(self, vel);
	end
	-- Slows down to nothing
	local left = 1 - self.SeveredTimer.ElapsedSimTimeMS / BLEED_TIME;
	if left > 0 then
		Bleeding.Trail(self, left);
	end
end
