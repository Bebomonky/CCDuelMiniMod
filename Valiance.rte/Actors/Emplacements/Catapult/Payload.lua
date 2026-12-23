-- Something thrown by a catapult. It breaks on the first thing it hits, and if it was fast enough, so does that.
-- What makes them different is in their stats script, which comes before this one.

-- In m/s. Anything slower than the first only stops, and anything slower than the second just breaks
local BREAK_SPEED = 2;
local BURST_SPEED = 13;

function Create(self)
	self.PayloadSpeed = 0;
	self.PayloadPitch = RangeRand(0.08, 0.12);
end

local function burn(self)
	if math.random() < 0.4 then
		local flame = CreateMOSParticle(math.random() < 0.4 and "Fire Puff Small" or "Flame Smoke 2", "Base.rte");
		flame.Pos = self.Pos + Vector(RangeRand(-4, 4), RangeRand(-6, 0));
		flame.Vel = self:GetRootParent().Vel + Vector(math.random(), 0):RadRotate(math.random() * math.pi * 2);
		flame.Lifetime = flame.Lifetime * RangeRand(0.5, 1);
		MovableMan:AddParticle(flame);
	end
end

local function raiseDust(self, count)
	for i = 1, count do
		local dust = CreateMOSParticle(math.random() < 0.3 and "Small Smoke Ball 1" or "Tiny Smoke Ball 1", "Base.rte");
		dust.Pos = self.Pos;
		dust.Vel = Vector(RangeRand(2, 35), 0):RadRotate(math.random() * math.pi * 2);
		dust.Lifetime = dust.Lifetime * RangeRand(2, 9);
		dust.AirThreshold = dust.AirThreshold * 0.5;
		dust.GlobalAccScalar = 0;
		MovableMan:AddParticle(dust);
	end
end

local function burst(self)
	if self.PayloadBurstSound then
		self.PayloadBurstSound:Play(self.Pos);
	end
	raiseDust(self, self.PayloadDust);
	if self.PayloadBlastStrength then
		-- See Thrown/Shared/AirBlast.lua: the strength is its mass times its speed, and the range is its lifetime times its speed
		local blast = CreateMOPixel("Bomb Air Blast Valiance", "Valiance.rte");
		blast.Pos = self.Pos;
		blast.Vel = Vector(10, 0);
		blast.Mass = self.PayloadBlastStrength / 10;
		blast.Lifetime = self.PayloadBlastRange / 10;
		MovableMan:AddParticle(blast);
	end
	if self.PayloadOnBurst then
		self.PayloadOnBurst(self);
	end
end

-- Matches need everybody in one piece for what comes after them, and mark them as mission critical
local function smash(mo)
	if not mo.MissionCritical then
		mo:GibThis();
	elseif IsActor(mo) then
		ToActor(mo).Health = 0;
	end
end

local function hit(self)
	local root = MovableMan:FindObjectByUniqueID(self.PayloadHitRoot);
	if not root or not IsMOSRotating(root) then
		return;
	end
	root = ToMOSRotating(root);
	if self.PayloadSpeed > BURST_SPEED then
		smash(root);
	elseif self.PayloadHitPart ~= self.PayloadHitRoot then
		local part = MovableMan:FindObjectByUniqueID(self.PayloadHitPart);
		if part and IsMOSRotating(part) then
			smash(ToMOSRotating(part));
		end
	end
end

function Update(self)
	if self:IsAttached() then
		if self.PayloadBurns then
			burn(self);
		end
		return;
	end
	
	-- The catapult sets this when it lets go. Otherwise it fell off, and there's nothing to be afraid of
	if not self.PayloadFlying and self:NumberValueExists("Valiance_Launched") then
		self.PayloadFlying = true;
		self.HitsMOs = true;
		self.PayloadFlySound:Play(self.Pos);
	end
	
	-- What it hit is dealt with here, and not in the middle of the game working out the collision
	if self.PayloadHit and self.PayloadSpeed > BREAK_SPEED then
		if self.PayloadHitRoot then
			hit(self);
		end
		if self.PayloadFlying and self.PayloadSpeed > BURST_SPEED then
			burst(self);
		end
		self:GibThis();
		return;
	end
	self.PayloadHit = false;
	self.PayloadHitRoot = nil;
	self.PayloadSpeed = self.Vel.Magnitude;
	
	if self.PayloadFlying then
		self.ToSettle = false;
		self.PayloadFlySound.Pos = self.Pos;
		self.PayloadFlySound.Volume = math.min(self.PayloadSpeed / 20, 1) + 0.1;
		self.PayloadFlySound.Pitch = self.PayloadSpeed / 35 + self.PayloadPitch;
		if self.PayloadBurns then
			burn(self);
		end
	end
end

function OnCollideWithTerrain(self, terrainID)
	self.PayloadHit = true;
end

function OnCollideWithMO(self, mo, root)
	if not self.PayloadHitRoot then
		self.PayloadHit = true;
		self.PayloadHitPart = mo.UniqueID;
		self.PayloadHitRoot = root.UniqueID;
	end
end

function Destroy(self)
	self.PayloadFlySound:Stop();
end
