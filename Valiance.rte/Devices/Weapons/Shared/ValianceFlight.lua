-- Shared by everything that's thrown, from throwing knives to greatswords: flying, hitting, sticking in things and lying around afterwards.
-- Works on self.State: "Held", "Thrown" (flying), "InTarget", "InTerrain" and "Loose". Whoever uses this sets it to "Thrown" and calls Flight.Update.
-- What it needs on self is described in Thrown/ThrowingAxe/ThrowingAxeStats.lua and Shared/WeaponThrow.lua.
require("MasterTerrainIDList")
local Projectile = require("Devices/Weapons/Shared/ValianceProjectile");
local Flight = {};

function Flight.Create(self)
	self.State = self:IsAttached() and "Held" or "Loose";
	self.HitRoots = {};
	self.StateTimer = Timer();
	self.Wiggle = 0;
end

-- Might have been picked up from the ground, or pulled out of somebody
function Flight.PickUp(self)
	self.State = "Held";
	self.Flying = false;
	self.PinStrength = 0;
	self.GetsHitByMOs = true;
	self.IgnoreTerrain = false;
	self.HitRoots = {};
end

-- The game gives thrown things the thrower's team, and nobody can pick up what's on their own team
local function belongToNobody(self)
	self.Team = Activity.NOTEAM;
	self.IgnoresTeamHits = false;
	self.IgnoreTerrain = false;
end

local function letGo(self)
	self.State = "Loose";
	belongToNobody(self);
	self.GetsHitByMOs = true;
	self.PinStrength = 0;
	self.HUDVisible = true;
	self.PlayBounce = true;
	self.StateTimer:Reset();
	if self.FlySound then
		self.FlySound:Stop();
	end
end

-- Point the business end at where we're going
local function pointForward(self)
	local angle = self.Vel.AbsRadAngle;
	if self.PointsUp then
		self.RotAngle = angle - math.pi / 2 + self.StickAngle * self.FlipFactor;
	else
		self.RotAngle = angle + (self.HFlipped and math.pi or 0);
	end
	self.AngularVel = 0;
	return Vector(self.IndividualRadius * self.StickDepth, 0):RadRotate(angle);
end

local function stop(self)
	belongToNobody(self);
	if self.FlySound then
		self.FlySound:Stop();
	end
	self.Vel = Vector();
	self.AngularVel = 0;
	self.PinStrength = 1000;
	self.StateTimer:Reset();
end

local function hitTarget(self, mo, hitPos)
	self.HitRoots[mo:GetRootParent().UniqueID] = true;
	
	local speed = self.Vel.Magnitude;
	local wounds = self.ThrowWounds;
	if self.FullDamageSpeed then
		wounds = math.max(1, math.floor(wounds * math.min((speed - 6) / (self.FullDamageSpeed - 6), 2) + 0.5));
	end
	
	-- Knocked aside by a weapon
	if Projectile.IsBlockingWeapon(mo) then
		Projectile.DealDamage(self, mo, hitPos, wounds, 1);
		self.MetalSound:Play(hitPos);
		Projectile.HitEffect(hitPos);
		letGo(self);
		self.Vel = Vector(self.Vel.X * -0.3, -4);
		self.AngularVel = RangeRand(-15, 15);
		return;
	end
	
	Projectile.HitEffects(self, mo, hitPos);
	Projectile.DealDamage(self, mo, hitPos, wounds, self.WoundMultiplier);
	if mo:IsInGroup("Shields") then
		mo:SendMessage("Mordhau_ShieldHit");
	end
	
	-- Blunt things don't stick
	if self.Blunt then
		local vel, spin = self.Vel * 0.3, self.AngularVel * 0.5;
		letGo(self);
		self.Vel = vel;
		self.AngularVel = spin;
		return;
	end
	
	local depth = pointForward(self);
	self.State = "InTarget";
	self.HUDVisible = false;
	self.StickID = mo.UniqueID;
	local offset = SceneMan:ShortestDistance(mo.Pos, hitPos - depth, SceneMan.SceneWrapsX):RadRotate(-mo.RotAngle);
	self.StickOffset = Vector(offset.X * mo.FlipFactor, offset.Y);
	self.StickRotation = self.RotAngle - mo.RotAngle;
	self.StickFlipped = mo.HFlipped;
	self.StickHFlipped = self.HFlipped;
	-- Don't get in the way of the next hit
	self.GetsHitByMOs = false;
	self.Wiggle = 1;
	self.Pos = hitPos - depth;
	stop(self);
end

local function hitTerrain(self, hitPos)
	local id = SceneMan:GetTerrMatter(hitPos.X, hitPos.Y);
	self.TerrainSounds[CompliSoundTerrainIDs[id] or "Concrete"]:Play(hitPos);
	Projectile.HitEffect(hitPos);
	if self.Blunt then
		letGo(self);
		return;
	end
	self.Pos = hitPos - pointForward(self);
	self.State = "InTerrain";
	self.HUDVisible = true;
	stop(self);
end

-- For when it touched the ground with something other than its front, which happens a lot to long things that spin.
-- Without this they'd skip along the ground for a very long way.
function Flight.TouchGround(self)
	if self.State ~= "Thrown" then
		return;
	end
	self.Flying = false;
	if not self.Blunt then
		for _, angle in ipairs({0, 40, -40, 80, -80}) do
			local ray = Vector(self.Vel.X, self.Vel.Y):SetMagnitude(self.IndividualRadius + 4):DegRotate(angle);
			local hitPos = Vector();
			if SceneMan:CastStrengthRay(self.Pos, ray, 5, hitPos, 0, 0, SceneMan.SceneWrapsX) then
				-- Sticks in at a slant instead of lying flat
				self.Vel = Vector(self.Vel.X, self.Vel.Y):SetMagnitude(1) + ray:SetMagnitude(1);
				hitTerrain(self, hitPos);
				return;
			end
		end
	end
	letGo(self);
	self.Vel = self.Vel * 0.25;
end

-- Whoever stands next to it can pick it up. The game feels around for things at random, and hardly ever finds something small near the feet.
local function offerToPickUp(self)
	for actor in MovableMan.Actors do
		if IsAHuman(actor) and actor.Status == Actor.STABLE and not actor.ItemInReach then
			local human = ToAHuman(actor);
			local arm = human.FGArm or (self:IsOneHanded() and human.BGArm) or nil;
			if arm then
				local offset = SceneMan:ShortestDistance(arm.JointPos, self.Pos, SceneMan.SceneWrapsX);
				if offset.X * human.FlipFactor > -10 and offset.Magnitude < human.IndividualRadius + arm.MaxLength + self.IndividualRadius then
					human.ItemInReach = self;
				end
			end
		end
	end
end

-- Call every update while it isn't held
function Flight.Update(self)
	if (self.State == "InTerrain" or self.State == "Loose") and self.Vel.Magnitude < 5 then
		offerToPickUp(self);
	end
	
	if self.State == "Thrown" then
		local speed = self.Vel.Magnitude;
		local ray = Vector(self.Vel.X, self.Vel.Y):SetMagnitude(speed * rte.PxTravelledPerFrame + self.IndividualRadius);
		
		if not self.Flying then
			self.Flying = true;
			self.HUDVisible = false;
			self.ThrowSound:Play(self.Pos);
			if self.FlySound then
				self.FlySound:Play(self.Pos);
			end
			if self.SpinSpeed then
				self.AngularVel = -speed * self.FlipFactor * self.SpinSpeed;
			end
			-- It leaves from an arm's length away, so check for somebody standing closer than that first
			local pos = Vector(self.Pos.X, self.Pos.Y);
			local back = Vector(self.Vel.X, self.Vel.Y):SetMagnitude(12 + speed * rte.PxTravelledPerFrame);
			if self.ThrownFrom then
				back = SceneMan:ShortestDistance(self.ThrownFrom, pos, SceneMan.SceneWrapsX);
			end
			self.Pos = pos - back;
			local mo, hitPos = Projectile.LookAhead(self, back + ray);
			-- A long weapon covers up whoever is right behind it, so look past its edges too
			if not mo and self.ThrownFrom then
				local side = Vector(back.X, back.Y):SetMagnitude(6):RadRotate(math.pi / 2);
				for _, offset in ipairs({side, side * -1}) do
					self.Pos = pos - back + offset;
					local sideMO, sidePos = Projectile.FindTarget(self, back);
					if sideMO then
						mo, hitPos = sideMO, sidePos;
						break;
					end
				end
			end
			self.Pos = pos;
			if mo then
				self.Flying = false;
				hitTarget(self, mo, hitPos);
				return;
			elseif hitPos and self.ThrownFrom then
				self.Flying = false;
				hitTerrain(self, hitPos);
				return;
			end
		end
		
		if self.FlySound then
			self.FlySound.Pos = self.Pos;
			self.FlySound.Volume = math.min(speed / 35, 1) + 0.05;
			self.FlySound.Pitch = speed / 35 + 1;
		end
		if self.IgnoreTerrain and self.StateTimer:IsPastSimMS(200) then
			self.IgnoreTerrain = false;
		end
		if self.SpinSound and self.StateTimer:IsPastSimMS(self.SpinSoundTime) then
			self.StateTimer:Reset();
			self.SpinSound:Play(self.Pos);
		end
		if not self.SpinSpeed then
			pointForward(self);
		end
		if self.Drag then
			self.Vel = self.Vel / (1 + TimerMan.DeltaTimeSecs * speed * self.Drag);
		end
		
		if speed < self.MinStickSpeed then
			self.Flying = false;
			letGo(self);
			return;
		end
		local mo, hitPos = Projectile.LookAhead(self, ray);
		if mo then
			self.Flying = false;
			hitTarget(self, mo, hitPos);
		elseif hitPos then
			self.Flying = false;
			hitTerrain(self, hitPos);
		end
		
	elseif self.State == "InTarget" then
		local mo = MovableMan:FindObjectByUniqueID(self.StickID);
		mo = mo and IsMOSRotating(mo) and ToMOSRotating(mo) or nil;
		if mo and mo.ID ~= rte.NoMOID and not self.StateTimer:IsPastSimMS(self.StickTime) then
			local mirrored = mo.HFlipped ~= self.StickFlipped;
			self.HFlipped = self.StickHFlipped ~= mirrored;
			self.Wiggle = math.max(0, self.Wiggle - TimerMan.DeltaTimeSecs * 4);
			self.RotAngle = mo.RotAngle + self.StickRotation * (mirrored and -1 or 1) + math.sin(self.Wiggle * math.pi * 4) * self.Wiggle * 0.15;
			self.Pos = mo.Pos + Vector(self.StickOffset.X * mo.FlipFactor, self.StickOffset.Y):RadRotate(mo.RotAngle);
			self.Vel = Vector();
			self.AngularVel = 0;
		else
			letGo(self);
		end
		
	elseif self.LieTime and self.StateTimer:IsPastSimMS(self.LieTime) then
		-- Lying around or stuck in the ground, and nobody came to pick it up
		self.ToSettle = true;
	end
end

return Flight;
