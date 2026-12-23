-- On the pieces of flesh and bone that fly off when somebody loses a head or a limb, or bursts. They trail blood, and splat when they hit the ground.
local Bleeding = require("Effects/Wounds/Bleeding");

local MAX_AGE = 15000;

function Create(self)
	Bleeding.Start(self);
	self.BurstSound = CreateSoundContainer("Head Bounce Valiance", "Valiance.rte");
end

function OnCollideWithTerrain(self, terrainID)
	Bleeding.Land(self);
end

function Update(self)
	local vel = Bleeding.Splat(self);
	-- Half of the fast ones burst
	if vel and vel.Magnitude > math.random(20, 29) and math.random() < 0.5 then
		Bleeding.Burst(self, vel);
		self.BurstSound:Play(self.Pos);
		self.ToDelete = true;
		return;
	end
	Bleeding.Trail(self);
	if self.Age > MAX_AGE then
		self.ToDelete = true;
	end
end
