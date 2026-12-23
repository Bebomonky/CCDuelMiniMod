-- Shared by every arrow and bolt. The arrow's own Stats script runs before this one and sets all the values used here.
require("MasterTerrainIDList")
local Projectile = require("Devices/Weapons/Shared/ValianceProjectile");

function Create(self)
	-- The engine moves things once before their script first runs, which could take us through somebody or into the ground
	-- unnoticed. So arrows are shot with next to no speed of their own, and take off here instead.
	local speed = self:NumberValueExists("Valiance_ArrowSpeed") and self:GetNumberValue("Valiance_ArrowSpeed") or self.LaunchSpeed;
	self.Vel = self.Vel + Vector(speed * self.FlipFactor, 0):RadRotate(self.RotAngle);
	
	local sounds = self.SoundNames or "Arrow";
	self.TerrainSounds = {};
	for _, name in ipairs({"Concrete", "Dirt", "Sand", "SolidMetal"}) do
		self.TerrainSounds[name] = CreateSoundContainer(sounds .. " Hit " .. name .. " Valiance", "Valiance.rte");
	end
	self.FleshSound = CreateSoundContainer(sounds .. " Hit Flesh Valiance", "Valiance.rte");
	self.MetalSound = CreateSoundContainer(sounds .. " Hit Metal Valiance", "Valiance.rte");
	self.BounceSound = CreateSoundContainer(sounds .. " Bounce Valiance", "Valiance.rte");
	self.WiggleSound = CreateSoundContainer("Arrow Wiggle Valiance", "Valiance.rte");
	self.WhistleSound = CreateSoundContainer("Arrow Whistle Valiance", "Valiance.rte");
	self.FlySound = CreateSoundContainer(sounds .. " FlyLoop Valiance", "Valiance.rte");
	self.FlySound:Play(self.Pos);
	if self.Whistles and self.Vel.Magnitude > 45 then
		self.WhistleSound.Pitch = self.FlyPitch;
		self.WhistleSound:Play(self.Pos);
	end
	
	self.HFlipped = false;
	self.RotAngle = self.Vel.AbsRadAngle;
	self.State = "Flying";
	self.HitRoots = {};
	self.StickDepth = RangeRand(0.1, 1);
	self.Wiggle = 0;
	self.DecayTimer = Timer();
	self.DecayTime = RangeRand(1000, 4000);
end

local function stopFlightSounds(self)
	self.FlySound:Stop();
	self.WhistleSound:Stop();
end

-- Someone might shout about archers
local function warnEnemies(self)
	for actor in MovableMan.Actors do
		if actor.Team ~= self.Team and actor.Health > 0 and IsAHuman(actor) and SceneMan:ShortestDistance(actor.Pos, self.Pos, SceneMan.SceneWrapsX).Magnitude < 120
		and SceneMan:CastStrengthSumRay(self.Pos, actor.Pos, 0, rte.grassID) < 300 then
			actor:SendMessage("Valiance_ArrowNearby");
			return;
		end
	end
end

-- Pierces is how many targets it can still go through before it sticks in one. True is the same as 1
local function goThrough(self)
	self.Pierces = type(self.Pierces) == "number" and self.Pierces > 1 and self.Pierces - 1 or false;
	self.Vel = self.Vel * 0.6;
end

local function hitTarget(self, mo, hitPos)
	local root = mo:GetRootParent();
	self.HitRoots[root.UniqueID] = true;
	-- It might get cut off, and then it's on its own
	self.HitRoots[mo.UniqueID] = true;
	-- The same goes for whatever they drop
	if IsAHuman(root) then
		for _, item in ipairs({ToAHuman(root).EquippedItem or false, ToAHuman(root).EquippedBGItem or false}) do
			if item then
				self.HitRoots[item.UniqueID] = true;
			end
		end
	end
	
	-- Blocked by a weapon: clatter off it
	if Projectile.IsBlockingWeapon(mo) then
		Projectile.DealDamage(self, mo, hitPos, self.WeaponWounds, 1);
		self.MetalSound:Play(hitPos);
		Projectile.HitEffect(hitPos);
		if IsAHuman(root) and math.random() < 0.3 then
			root:SendMessage("Valiance_ArrowNearby");
		end
		if self.Unstoppable and self.Pierces then
			goThrough(self);
			return;
		end
		stopFlightSounds(self);
		self.Pos = hitPos;
		self:GibThis();
		return;
	end
	
	local speed = self.Vel.Magnitude;
	Projectile.HitEffects(self, mo, hitPos);
	
	Projectile.DealDamage(self, mo, hitPos, self.ArrowWounds, 1.1 + self.WoundMultiplier * speed / self.WoundMultiplierSpeed);
	if mo:IsInGroup("Shields") then
		mo:SendMessage("Mordhau_ShieldHit");
	end
	
	if self.Pierces and (self.Unstoppable or not mo:IsInGroup("Shields")) then
		goThrough(self);
		return;
	end
	
	stopFlightSounds(self);
	self.StickID = mo.UniqueID;
	local offset = SceneMan:ShortestDistance(mo.Pos, hitPos, SceneMan.SceneWrapsX):RadRotate(-mo.RotAngle);
	self.StickOffset = Vector(offset.X * mo.FlipFactor, offset.Y);
	self.StickAngle = self.RotAngle - mo.RotAngle;
	self.StickFlipped = mo.HFlipped;
	self.Wiggle = 2;
	self.WiggleSound:Play(hitPos);
	self.State = "InTarget";
	self.DecayTimer:Reset();
	self.Pos = hitPos;
	self.Vel = Vector();
	self.AngularVel = 0;
	self.PinStrength = 1000;
end

local function hitTerrain(self, hitPos)
	local id = SceneMan:GetTerrMatter(hitPos.X, hitPos.Y);
	local sound = self.TerrainSounds[CompliSoundTerrainIDs[id] or "Concrete"];
	sound:Play(hitPos);
	Projectile.HitEffect(hitPos);
	stopFlightSounds(self);
	if math.random() < 0.05 then
		warnEnemies(self);
	end
	self.Pos = hitPos - Vector(self.IndividualRadius * self.StickDepth, 0):RadRotate(self.RotAngle);
	self.Vel = Vector();
	self.AngularVel = 0;
	self.PinStrength = 1000;
	self.State = "InTerrain";
	self.DecayTimer:Reset();
	self.DecayTime = self.DecayTime * 0.5;
end

function Update(self)
	if self.State == "Flying" then
		local speed = self.Vel.Magnitude;
		self.RotAngle = self.Vel.AbsRadAngle;
		self.AngularVel = 0;
		self.FlySound.Pos = self.Pos;
		self.WhistleSound.Pos = self.Pos;
		self.FlySound.Volume = math.min(speed / self.FlyVolumeSpeed, 2) + 0.05;
		self.FlySound.Pitch = speed / self.FlyPitchSpeed + self.FlyPitch;
		
		-- Too slow to stick into anything
		if speed < 13 then
			stopFlightSounds(self);
			self.State = "Loose";
			return;
		end
		
		local ray = Vector(self.Vel.X, self.Vel.Y):SetMagnitude(speed * rte.PxTravelledPerFrame + self.IndividualRadius);
		local mo, hitPos = Projectile.LookAhead(self, ray);
		if mo then
			hitTarget(self, mo, hitPos);
		elseif hitPos then
			hitTerrain(self, hitPos);
		end
	elseif self.State == "InTarget" then
		local mo = MovableMan:FindObjectByUniqueID(self.StickID);
		mo = mo and IsMOSRotating(mo) and ToMOSRotating(mo) or nil;
		if mo and mo.ID ~= rte.NoMOID and not self.DecayTimer:IsPastSimMS(self.DecayTime) then
			local angle = self.StickAngle;
			if mo.HFlipped ~= self.StickFlipped then
				angle = math.pi - angle;
			end
			self.Wiggle = math.max(0, self.Wiggle - TimerMan.DeltaTimeSecs * 4);
			self.RotAngle = mo.RotAngle + angle + math.sin(self.Wiggle * math.pi * 4) * self.Wiggle * 0.15;
			self.Pos = mo.Pos + Vector(self.StickOffset.X * mo.FlipFactor, self.StickOffset.Y):RadRotate(mo.RotAngle) - Vector(self.IndividualRadius * self.StickDepth, 0):RadRotate(self.RotAngle);
			self.Vel = Vector();
			self.AngularVel = 0;
		else
			self.PinStrength = 0;
			self.State = "Loose";
		end
	elseif self.State == "InTerrain" then
		if self.DecayTimer:IsPastSimMS(self.DecayTime) then
			self.ToSettle = true;
		end
	end
end

function OnCollideWithTerrain(self, terrainID)
	if self.State == "Loose" then
		if not self.Bounced then
			self.Bounced = true;
			self.BounceSound:Play(self.Pos);
			if math.random() < 0.8 then
				self:GibThis();
			end
		else
			self.ToSettle = true;
		end
	end
end

function Destroy(self)
	stopFlightSounds(self);
end
