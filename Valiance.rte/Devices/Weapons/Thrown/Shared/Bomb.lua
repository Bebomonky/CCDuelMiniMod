-- Shared by the bombs with a fuse: lighting it, going off, smoke and noise. What flies out of them is in their ini.
-- The bomb's own Stats script runs before this one and sets all the values used here.
require("MasterTerrainIDList")

function Create(self)
	self.LightTimer = Timer();
	self.LastVel = Vector(self.Vel.X, self.Vel.Y);
	self.BounceTimer = Timer();
	self.PlayNose = true;
end

function OnAttach(self, newParent)
	self.EquipSound:Play(self.Pos);
end

function Update(self)
	self.Impact = (self.Vel - self.LastVel).Magnitude;
	self.LastVel = Vector(self.Vel.X, self.Vel.Y);
	
	if self.FuseTimer then
		self.FuseSound.Pos = self.Pos;
		if self.FuseTimer:IsPastSimMS(self.FuseTime) then
			self:GibThis();
		elseif self.PlayNose and self.FuseTimer:IsPastSimMS(self.FuseTime - 150) then
			self.PlayNose = false;
			self.ExplodeNoseSound:Play(self.Pos);
		end
	elseif self.Lit then
		if self.LightTimer:IsPastSimMS(200) then
			self.FuseTimer = Timer();
			self.FuseSound:Play(self.Pos);
		end
	elseif self:IsActivated() then
		self.Lit = true;
		self.LightTimer:Reset();
		self.LightSound:Play(self.Pos);
		if self.OnLit then
			self.OnLit(self);
		end
	end
end

function OnCollideWithTerrain(self, terrainID)
	if self.Impact and self.Impact > 3 and self.BounceTimer:IsPastSimMS(200) then
		self.BounceTimer:Reset();
		self.BounceSounds[CompliSoundTerrainIDs[terrainID] or "Concrete"]:Play(self.Pos);
	end
end

local function smoke(self, preset, velocity, lifetime, gravity)
	local particle = CreateMOSParticle(preset, "Base.rte");
	particle.Pos = self.Pos;
	particle.Vel = self.Vel + velocity;
	particle.Lifetime = particle.Lifetime * RangeRand(0.9, 1.6) * lifetime;
	particle.AirThreshold = particle.AirThreshold * 0.5;
	particle.GlobalAccScalar = gravity;
	MovableMan:AddParticle(particle);
	return particle;
end

function Destroy(self)
	self.FuseSound:Stop();
	-- This also runs when it's just taken away, like when picking another weapon in the menu
	if self.ToSettle or not (self.Lit or self.WoundCount >= self.GibWoundLimit) then
		return;
	end
	
	local anywhere = function (speed)
		return Vector(speed, 0):RadRotate(RangeRand(-math.pi, math.pi));
	end
	for i = 1, 20 do
		smoke(self, math.random() < 0.26 and "Tiny Smoke Ball 1" or "Small Smoke Ball 1", anywhere(100 * RangeRand(0.1, 0.9)), 9, 0);
		smoke(self, "Tiny Smoke Ball 1", anywhere(45 * RangeRand(0.1, 0.9)), 9, 0);
	end
	for i = 1, 50 do
		smoke(self, "Tiny Smoke Ball 1", anywhere(120 * RangeRand(0.1, 0.9)), 22, -0.0001);
	end
	for i = 1, 26 do
		local flame = smoke(self, "Flame Smoke 1 Micro", anywhere(150 * RangeRand(0.9, 1.1)), 22, 0);
		flame.AirResistance = flame.AirResistance * 2.5;
		flame.Team = self.Team;
		flame.IgnoresTeamHits = true;
	end
	
	-- Indoors if there's something overhead in most directions
	local open = 0;
	for _, angle in ipairs({-45, -22.5, 0, 22.5, 45}) do
		if SceneMan:CastObstacleRay(self.Pos, Vector(0, -700):DegRotate(angle), Vector(), Vector(), self.RootID, self.Team, 128, 7) < 0 then
			open = open + 1;
		end
	end
	if open >= 2 then
		self.OutdoorsSound:Play(self.Pos);
	else
		self.IndoorsSound:Play(self.Pos);
	end
end
