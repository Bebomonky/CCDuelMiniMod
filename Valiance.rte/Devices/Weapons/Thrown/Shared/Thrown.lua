-- Shared by the throwing knife, throwing axe and javelin.
-- The weapon's own Stats script runs before this one and sets all the values used here.
require("MasterTerrainIDList")
local Projectile = require("Devices/Weapons/Shared/ValianceProjectile");

function Create(self)
	self.State = self:IsAttached() and "Held" or "Loose";
	self.HitRoots = {};
	self.StateTimer = Timer();
	self.PrepTimer = Timer();
	self.Preparing = false;
	self.PlayBounce = true;
	self.Wiggle = 0;
end

function OnAttach(self, newParent)
	-- Might have been picked up from the ground, or pulled out of somebody
	self.State = "Held";
	self.PinStrength = 0;
	self.Preparing = false;
	self.PlayBounce = true;
	self.HUDVisible = true;
	self.HitRoots = {};
	self:Deactivate();
	self.EquipSound:Play(self.Pos);
end

function OnDetach(self)
	self.State = self:IsActivated() and "Thrown" or "Loose";
	self.InheritedRotAngleOffset = 0;
	self.StateTimer:Reset();
end

local function letGo(self)
	self.State = "Loose";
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
	self.Pos = hitPos - pointForward(self);
	self.State = "InTerrain";
	self.HUDVisible = true;
	stop(self);
end

function Update(self)
	if self.State == "Held" then
		local parent = self:GetRootParent();
		parent = IsAHuman(parent) and ToAHuman(parent) or nil;
		if not parent then
			return;
		end
		
		-- The engine never lets go of the trigger for thrown things. Do it here, or just dropping one later would count as a throw.
		-- The actual throw happens right after the trigger is released, so leave it a moment.
		if not self:IsActivated() or parent:GetController():IsState(Controller.WEAPON_FIRE) then
			self.StateTimer:Reset();
		elseif self.StateTimer:IsPastSimMS(100) then
			self:Deactivate();
		end
		
		-- Carried upright, and brought level to throw
		if self.CarryAngle then
			if not self:IsActivated() then
				self.PrepTimer:Reset();
			end
			local factor = math.min(self.PrepTimer.ElapsedSimTimeMS / 500, 1);
			local level = 0;
			local arm = self:GetParent();
			if arm and IsArm(arm) then
				level = (parent:GetAimAngle(false) * self.FlipFactor + parent.RotAngle - arm.RotAngle) * self.FlipFactor;
				level = (level + math.pi) % (math.pi * 2) - math.pi;
			end
			self.InheritedRotAngleOffset = self.CarryAngle * (1 - factor) + level * factor;
		end
		
	elseif self.State == "Thrown" then
		local speed = self.Vel.Magnitude;
		local ray = Vector(self.Vel.X, self.Vel.Y):SetMagnitude(speed * rte.PxTravelledPerFrame + self.IndividualRadius);
		
		if not self.Flying then
			self.Flying = true;
			self.HUDVisible = false;
			self.ThrowSound:Play(self.Pos);
			if self.FlySound then
				self.FlySound:Play(self.Pos);
			end
			if self.PointsUp then
				self.AngularVel = -speed * self.FlipFactor * self.SpinSpeed;
			end
			-- It leaves from an arm's length away, so check for somebody standing closer than that first
			local pos = Vector(self.Pos.X, self.Pos.Y);
			local back = Vector(self.Vel.X, self.Vel.Y):SetMagnitude(12 + speed * rte.PxTravelledPerFrame);
			self.Pos = pos - back;
			local mo, hitPos = Projectile.LookAhead(self, back + ray);
			self.Pos = pos;
			if mo then
				self.Flying = false;
				hitTarget(self, mo, hitPos);
				return;
			end
		end
		
		if self.FlySound then
			self.FlySound.Pos = self.Pos;
			self.FlySound.Volume = math.min(speed / 35, 1) + 0.05;
			self.FlySound.Pitch = speed / 35 + 1;
		end
		if self.SpinSound and self.StateTimer:IsPastSimMS(self.SpinSoundTime) then
			self.StateTimer:Reset();
			self.SpinSound:Play(self.Pos);
		end
		if not self.PointsUp then
			pointForward(self);
			self.Vel = self.Vel / (1 + TimerMan.DeltaTimeSecs * speed / 100);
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
		
	elseif self.StateTimer:IsPastSimMS(self.LieTime) then
		-- Lying around or stuck in the ground, and nobody came to pick it up
		self.ToSettle = true;
	end
end

function OnCollideWithTerrain(self, terrainID)
	-- A glancing hit on the ground while flying only slows it down, and Update decides whether it's still fast enough to be dangerous
	if self.State == "Loose" and self.PlayBounce and self.Vel.Magnitude > 5 then
		self.PlayBounce = false;
		self.BounceSound:Play(self.Pos);
	end
end

function Destroy(self)
	if self.FlySound then
		self.FlySound:Stop();
	end
end
