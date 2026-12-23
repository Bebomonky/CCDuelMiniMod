-- Shared by arrows, bolts and thrown weapons: finding what they hit, and hurting it.
-- They look ahead with rays and deal their damage as wounds, the same way MordhauSystem weapons do.
-- What they need on self: FleshSound, MetalSound, Dismembers and HitRoots (what they've already been through).
local Projectile = {};

function Projectile.HitEffect(pos)
	local effect = CreateMOSRotating("Arrow Hit Effect Valiance", "Valiance.rte");
	effect.Pos = pos;
	MovableMan:AddParticle(effect);
	effect:GibThis();
end

-- Things that projectiles fly through: held weapons that aren't blocking, and loose decorative cloth.
function Projectile.IsPassable(mo)
	if IsHeldDevice(mo) then
		local device = ToHeldDevice(mo);
		return device:IsAttached() and not device:IsInGroup("Shields") and not device.GetsHitByMOsWhenHeld;
	end
	return IsAttachable(mo) and mo.DamageMultiplier == 0;
end

-- A shield is often covered by the hand and weapon in front of it, so the ray can miss it.
-- Returns the held shield and where the arrow crossed it, if it did so on the way to hitPos.
function Projectile.FindShield(self, mo, hitPos)
	local root = mo:GetRootParent();
	if not IsAHuman(root) then
		return nil;
	end
	root = ToAHuman(root);
	for _, item in ipairs({root.EquippedItem or false, root.EquippedBGItem or false}) do
		if item and item:IsInGroup("Shields") then
			local shield = ToHeldDevice(item);
			local toLocal = function (pos)
				local offset = SceneMan:ShortestDistance(shield.Pos, pos, SceneMan.SceneWrapsX):RadRotate(-shield.RotAngle);
				return Vector(offset.X * shield.FlipFactor, offset.Y);
			end
			-- The front of the shield faces forward, so its outside is at positive X
			local from, to = toLocal(self.Pos), toLocal(hitPos);
			if from.X > 0 and to.X < from.X then
				local factor = math.min(from.X / (from.X - to.X), 1);
				local y = from.Y + (to.Y - from.Y) * factor;
				local top = shield.SpriteOffset.Y;
				local bottom = top + shield:GetSpriteHeight();
				-- Set by shields that have lost a piece
				if shield:NumberValueExists("Valiance_ShieldCoverTop") then
					top = shield:GetNumberValue("Valiance_ShieldCoverTop");
				end
				if shield:NumberValueExists("Valiance_ShieldCoverBottom") then
					bottom = shield:GetNumberValue("Valiance_ShieldCoverBottom");
				end
				-- Allow for the hit being on the hand holding it
				if to.X < 6 and y > top and y < bottom then
					return shield, self.Pos + SceneMan:ShortestDistance(self.Pos, hitPos, SceneMan.SceneWrapsX) * factor;
				end
			end
		end
	end
	return nil;
end

-- Returns the first thing in the way that can be hit, and where
function Projectile.FindTarget(self, ray)
	local ignore = {self.ID};
	for i = 1, 8 do
		local id = SceneMan:CastMORay(self.Pos, ray, ignore, self.Team, 0, true, 0);
		if id == rte.NoMOID then
			return nil;
		end
		local pos = SceneMan:GetLastRayHitPos();
		local mo = MovableMan:GetMOFromID(id);
		if mo and IsMOSRotating(mo) then
			mo = ToMOSRotating(mo);
			if not Projectile.IsPassable(mo) and not self.HitRoots[mo:GetRootParent().UniqueID] then
				pos = Vector(pos.X, pos.Y);
				if not mo:IsInGroup("Shields") then
					local shield, shieldPos = Projectile.FindShield(self, mo, pos);
					if shield then
						return shield, shieldPos;
					end
				end
				return mo, pos;
			end
		end
		table.insert(ignore, id);
	end
	return nil;
end

function Projectile.DealDamage(self, mo, hitPos, wounds, multiplier)
	local root = mo:GetRootParent();
	local isLimb = IsActor(root) and IsAttachable(mo) and ToAttachable(mo):IsAttached() and (IsArm(mo) or IsLeg(mo) or (IsAHuman(root) and ToAHuman(root).Head and ToAHuman(root).Head.UniqueID == mo.UniqueID));
	
	-- Heavy bolts take limbs clean off instead of bursting them
	if self.Dismembers and isLimb and (mo.WoundCount + wounds >= mo.GibWoundLimit or (ToActor(root).Health < 10 and math.random() < 0.5)) then
		ToAttachable(mo):RemoveFromParent(true, true);
		mo.Vel = mo.Vel + self.Vel * 0.2;
		return;
	end
	
	-- See Actors/Shared/Scripts/Moves/CutOff.lua
	if self.Dismembers and isLimb then
		root:SendMessage("Valiance_CutHit", {partID = mo.UniqueID, direction = self.Vel.X < 0 and -1 or 1});
	end
	
	-- Things without health only care about the number of wounds
	if not isLimb and not IsActor(mo) then
		wounds = math.max(1, math.floor(wounds * multiplier + 0.5));
		multiplier = 1;
	end
	
	local woundName = mo:GetEntryWoundPresetName();
	if woundName ~= "" then
		local offset = SceneMan:ShortestDistance(mo.Pos, hitPos, SceneMan.SceneWrapsX);
		local angle = offset.AbsRadAngle - mo.RotAngle;
		offset = Vector(offset.X * mo.FlipFactor, offset.Y):RadRotate(-mo.RotAngle * mo.FlipFactor);
		for i = 1, wounds do
			local wound = CreateAEmitter(woundName);
			wound.DamageMultiplier = multiplier;
			wound.InheritedRotAngleOffset = angle;
			wound.DrawAfterParent = true;
			mo:AddWound(wound, offset, true);
		end
	end
	mo:AddAbsImpulseForce(self.Vel * self.Mass, hitPos);
end

-- Blood, sparks and sounds for hitting something
function Projectile.HitEffects(self, mo, hitPos)
	local material = mo.Material.PresetName;
	local woundName = mo:GetEntryWoundPresetName();
	if string.find(woundName, "Flesh") or string.find(material, "Flesh") then
		local blood = CreateMOSParticle("Blood Spray Particle", "Base.rte");
		blood.Pos = hitPos;
		blood.Vel = self.Vel * RangeRand(-0.1, -0.05);
		MovableMan:AddParticle(blood);
		self.FleshSound:Play(hitPos);
	else
		self.MetalSound:Play(hitPos);
	end
	if string.find(woundName, "Chain") then
		CreateSoundContainer("Chain Bladed Add Valiance", "Valiance.rte"):Play(hitPos);
	elseif string.find(woundName, "Plate") then
		CreateSoundContainer("Plate Bladed Add Valiance", "Valiance.rte"):Play(hitPos);
	end
	Projectile.HitEffect(hitPos);
end

-- Looks along ray for something to hit, and for the ground, so that nobody is hit through a wall.
-- Returns the thing and where it was hit, or nil and where the ground is, or nothing at all.
function Projectile.LookAhead(self, ray)
	local wallPos = Vector();
	local wall = SceneMan:CastStrengthRay(self.Pos, ray, 5, wallPos, 0, 0, SceneMan.SceneWrapsX);
	if wall then
		ray = SceneMan:ShortestDistance(self.Pos, wallPos, SceneMan.SceneWrapsX);
	end
	local mo, hitPos = Projectile.FindTarget(self, ray);
	if mo then
		return mo, hitPos;
	end
	return nil, wall and wallPos or nil;
end

-- Whether this is a weapon that's blocking (the ones that aren't are flown through)
function Projectile.IsBlockingWeapon(mo)
	return IsHeldDevice(mo) and not mo:IsInGroup("Shields") and ToHeldDevice(mo):IsAttached();
end

return Projectile;
