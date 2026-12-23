-- Shared by all the moves: what can be done when, finding what they hit, whether it was blocked, and hurting it.
local Projectile = require("Devices/Weapons/Shared/ValianceProjectile");
local Shared = {};

-- The Commander has heavier versions of these sounds
function Shared.CreateSound(self, name)
	local suffix = self.PresetName == "Commander" and " Valiance Commander" or " Valiance";
	return CreateSoundContainer(name .. suffix, "Valiance.rte");
end

-- Heavier warriors hit harder and throw further. An unarmoured one weighs about 130.
function Shared.GetWeight(self, divisor)
	return math.max(1, (self.Mass - 130) / divisor);
end

-- Returns the first thing in the way and where it was hit, or nil and where the ground is, or nothing at all.
-- Held weapons that aren't blocking are ignored, just like by arrows.
function Shared.Look(self, from, ray)
	local looker = {Pos = from, ID = self.ID, Team = self.Team, HitRoots = {}};
	return Projectile.LookAhead(looker, ray);
end

-- Same, for things close to the ground: feet sink into loose dirt, so only what stands up as high as from counts as a wall.
function Shared.LookLow(self, from, ray)
	local wallPos = Vector();
	if SceneMan:CastStrengthRay(from, Vector(ray.X, 0), 5, wallPos, 0, 0, SceneMan.SceneWrapsX) then
		return nil, wallPos;
	end
	local looker = {Pos = from, ID = self.ID, Team = self.Team, HitRoots = {}};
	return Projectile.FindTarget(looker, ray);
end

-- A blocking weapon or a parrying shield stops everything. Tells them about it, and returns true if they did.
function Shared.IsBlocked(self, mo, hitPos, wounds)
	if not IsHeldDevice(mo) or not ToHeldDevice(mo):IsAttached() then
		return false;
	end
	if mo:IsInGroup("Weapons - Mordhau Melee") then
		if mo:NumberValueExists("Mordhau_CurrentlyBlockingOrParrying") then
			local messageTable = {};
			messageTable.senderUniqueID = self.UniqueID;
			messageTable.attackType = "Stab";
			messageTable.attackDamage = wounds;
			messageTable.attackWoundDamageMultiplier = 1;
			messageTable.staminaDamage = 5 * wounds;
			messageTable.hitPos = Vector(hitPos.X, hitPos.Y);
			mo:SendMessage("Mordhau_ReceiveBlockableAttack", messageTable);
		end
		return true;
	elseif mo:NumberValueExists("Mordhau_ShieldCurrentlyParrying") then
		mo:SendMessage("Mordhau_ShieldHit");
		return true;
	end
	return false;
end

function Shared.Hurt(self, mo, hitPos, wounds, dismembers)
	local hitter = {Dismembers = dismembers, Vel = self.Vel, Mass = 0};
	Projectile.DealDamage(hitter, mo, hitPos, wounds, 1);
	if mo:IsInGroup("Shields") then
		mo:SendMessage("Mordhau_ShieldHit");
	end
end

-- Interrupts whatever they're attacking with
function Shared.Flinch(actor)
	actor:SendMessage("Mordhau_HitFlinch");
	if IsAHuman(actor) then
		local human = ToAHuman(actor);
		if human.EquippedItem then
			human.EquippedItem:SendMessage("Mordhau_HitFlinch");
		end
		if human.EquippedBGItem then
			human.EquippedBGItem:SendMessage("Mordhau_HitFlinch");
		end
	end
end

function Shared.IsHeadOf(mo, actor)
	return IsAHuman(actor) and ToAHuman(actor).Head and ToAHuman(actor).Head.UniqueID == mo.UniqueID;
end

function Shared.IsMadeOfFlesh(mo)
	return string.find(mo:GetEntryWoundPresetName(), "Flesh") ~= nil or string.find(mo.Material.PresetName, "Flesh") ~= nil;
end

-- Whether they're in the middle of swinging a weapon
function Shared.IsSwinging(self)
	return self.EquippedItem ~= nil and self.EquippedItem:NumberValueExists("Mordhau_AIWeaponCurrentlyAttacking");
end

-- Whether they're free to start something that takes the whole body
function Shared.CanStart(self)
	return self.Status == Actor.STABLE and self.Health > 0 and not self.ValianceRiding and not self.ValianceCrewing and not self.ValianceKicking and not self.ValianceCharging and not self.ValianceLedgeGrabbing
	and not self.ValianceFistsBusy and not Shared.IsSwinging(self);
end

-- Aiming behind them would turn them around, so aim just as far up or down in front instead.
-- The pie menu uses the aim to choose from it, so leave that alone.
function Shared.AimForward(controller, flipFactor)
	local aim = controller.AnalogAim;
	if aim.X * flipFactor < 0 and not controller:IsState(Controller.PIE_MENU_ACTIVE) then
		controller.AnalogAim = Vector(-aim.X, aim.Y);
	end
end

function Shared.StopFeet(controller)
	controller:SetState(Controller.MOVE_LEFT, false);
	controller:SetState(Controller.MOVE_RIGHT, false);
	controller:SetState(Controller.BODY_JUMP, false);
	controller:SetState(Controller.BODY_JUMPSTART, false);
end

function Shared.StopHands(controller)
	controller:SetState(Controller.WEAPON_FIRE, false);
	controller:SetState(Controller.WEAPON_PRIMARY_HOTKEY, false);
	controller:SetState(Controller.WEAPON_AUXILIARY_HOTKEY, false);
end

-- Horses without a rider, and catapults and ballistas that belong to nobody. The usual AI attacks everyone who isn't on its own team
function Shared.IsFree(mo)
	if mo:NumberValueExists("Valiance_Horse") then
		return not mo:NumberValueExists("Valiance_HorseRider");
	end
	return mo.Team == Activity.NOTEAM and mo:StringValueExists("Valiance_SiegeEngine");
end

-- side is optional, and leaves out everyone who isn't on that side of us: -1 for left, 1 for right
function Shared.FindClosestEnemy(self, range, side)
	local closest, closestDistance = nil, range;
	for actor in MovableMan.Actors do
		if actor.Team ~= self.Team and actor.Health > 0 and not Shared.IsFree(actor) then
			local offset = SceneMan:ShortestDistance(self.Pos, actor.Pos, SceneMan.SceneWrapsX);
			if offset.Magnitude < closestDistance and (not side or offset.X * side > 0) then
				closest, closestDistance = actor, offset.Magnitude;
			end
		end
	end
	return closest;
end

function Shared.CanSee(self, mo)
	local line = SceneMan:ShortestDistance(self.EyePos, mo.Pos, SceneMan.SceneWrapsX);
	return not SceneMan:CastStrengthRay(self.EyePos, line, 5, Vector(), 0, rte.grassID, SceneMan.SceneWrapsX);
end

return Shared;
