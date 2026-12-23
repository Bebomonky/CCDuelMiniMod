-- Shared by everything that trails blood through the air: bits of flesh and bone (ExtraGore.lua), and whole heads and limbs (SeveredGore.lua).
local Bleeding = {};

local function addBlood(self, particle, vel, spread)
	particle.Pos = self.Pos + Vector(RangeRand(-2, 2), RangeRand(-2, 2));
	particle.Vel = vel * RangeRand(0.6, 0.8) + Vector(RangeRand(-spread, spread), RangeRand(-spread, spread));
	particle.Lifetime = particle.Lifetime * RangeRand(0.8, 1.2);
	MovableMan:AddParticle(particle);
end

local function addSpray(self, vel, spread)
	local size = math.random(3) == 1 and "Small" or "Tiny";
	addBlood(self, CreateMOSParticle("Blood " .. size .. " Spray Particle Valiance", "Valiance.rte"), vel, spread);
end

local function addDrops(self, count, vel, spread)
	for i = 1, count do
		addBlood(self, CreateMOPixel("Drop Blood", "Base.rte"), vel, spread);
	end
end

function Bleeding.Start(self)
	self.SplatSound = CreateSoundContainer("Blood Splat Valiance", "Valiance.rte");
	self.BleedTimer = Timer();
	self.BleedDelay = 100;
	self.HasLanded = false;
end

-- Call when it touches the ground. Only the first time counts
function Bleeding.Land(self)
	if not self.HasLanded then
		self.HasLanded = true;
		self.SplatVel = Vector(self.Vel.X, self.Vel.Y);
	end
end

-- amount is optional: 1 for the usual, down to 0 for nothing
function Bleeding.Trail(self, amount)
	if self.BleedTimer:IsPastSimMS(self.BleedDelay) then
		self.BleedTimer:Reset();
		self.BleedDelay = math.random(30, 200);
		if math.random() > (amount or 1) then
			return;
		end
		if math.random(3) == 1 then
			addSpray(self, self.Vel, 1);
		end
		if math.random(2) == 1 then
			addDrops(self, math.random(3), self.Vel, 5);
		end
	end
end

-- Returns how fast it was when it just landed, or nil
function Bleeding.Splat(self)
	local vel = self.SplatVel;
	if vel then
		self.SplatVel = nil;
		self.SplatSound:Play(self.Pos);
		return vel;
	end
	return nil;
end

function Bleeding.Burst(self, vel)
	addDrops(self, math.random(0, 6), vel, 16);
	for i = 1, math.random(0, 5) do
		addSpray(self, vel, 5);
	end
end

return Bleeding;
