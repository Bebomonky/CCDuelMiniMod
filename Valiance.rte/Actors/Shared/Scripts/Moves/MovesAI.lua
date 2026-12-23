-- Teaches the computer to kick, to show off, to fight when it has nothing in its hands, and to leave horses, catapults and ballistas alone when nobody's using them.
-- Added by Moves.lua, because it has to come after MordhauMeleeAI, which decides everything else.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");

-- How far they can see past a horse
local SIGHT_RANGE = 450;

function Create(self)
	self.ValianceMovesAITimer = Timer();
	self.ValianceMovesAILookTimer = Timer();
	self.ValianceMovesAIKickRange = 40;
	self.ValianceMovesAIFlourishTimer = Timer();
	self.ValianceMovesAIFlourishDelay = RangeRand(800, 2500);
end

-- Only while there's room, and nothing better to do
local function maybeFlourish(self, weapon, distance)
	if distance > 60 and self.ValianceMovesAIFlourishTimer:IsPastSimMS(self.ValianceMovesAIFlourishDelay) then
		self.ValianceMovesAIFlourishTimer:Reset();
		self.ValianceMovesAIFlourishDelay = RangeRand(800, 2500);
		self.ValianceFlourishInput = math.random() < 0.2 and not Shared.IsSwinging(self) and not weapon:NumberValueExists("Mordhau_CurrentlyBlockingOrParrying");
	end
end

local function wantsToKick(self, distance)
	-- In percent
	local chance = 3 + 25 * self.MeleeAI.skill;
	return distance < self.ValianceMovesAIKickRange and RangeRand(0, 100) < chance and self.ValianceKickCooldownTimer:IsPastSimMS(self.ValianceKickCooldown);
end

-- Horses, catapults and ballistas that stand around belong to nobody, and the usual AI attacks everyone who isn't on its own team
local function isFree(mo)
	return mo.Team == Activity.NOTEAM and (mo:NumberValueExists("Valiance_Horse") or mo:StringValueExists("Valiance_SiegeEngine"));
end

-- side is optional, and leaves out everyone who isn't on that side of us: -1 for left, 1 for right
local function findClosestEnemy(self, range, side)
	local closest, closestDistance = nil, range;
	for actor in MovableMan.Actors do
		if actor.Team ~= self.Team and actor.Health > 0 and not isFree(actor) then
			local offset = SceneMan:ShortestDistance(self.Pos, actor.Pos, SceneMan.SceneWrapsX);
			if offset.Magnitude < closestDistance and (not side or offset.X * side > 0) then
				closest, closestDistance = actor, offset.Magnitude;
			end
		end
	end
	return closest;
end

local function ignoreFree(self)
	local spotTargets = self.AI.SpotTargets;
	self.AI.SpotTargets = function (...)
		local mo, hitPoint = spotTargets(...);
		if not mo or not isFree(mo) then
			return mo, hitPoint;
		end
		-- See past it, or anyone could hide behind one
		local side = SceneMan:ShortestDistance(self.Pos, mo.Pos, SceneMan.SceneWrapsX).X < 0 and -1 or 1;
		local enemy = findClosestEnemy(self, SIGHT_RANGE, side);
		if enemy then
			local line = SceneMan:ShortestDistance(self.EyePos, enemy.Pos, SceneMan.SceneWrapsX);
			if not SceneMan:CastStrengthRay(self.EyePos, line, 5, Vector(), 0, rte.grassID, SceneMan.SceneWrapsX) then
				return enemy, Vector(enemy.Pos.X, enemy.Pos.Y);
			end
		end
		return nil;
	end
end

function ThreadedUpdateAI(self)
	if self.AI and self.AI.SpotTargets then
		if self.ValianceMovesAIFor ~= self.AI then
			self.ValianceMovesAIFor = self.AI;
			ignoreFree(self);
		end
		-- Its rider just got off, or was knocked off
		local target = self.AI.Target;
		if target and MovableMan:ValidMO(target) and isFree(target) then
			self.AI.Target = nil;
		end
	end
	
	if self.Status ~= Actor.STABLE or not self.AI or not self.MeleeAI then
		self.ValianceMovesAITarget = nil;
		return;
	end
	local controller = self:GetController();
	local target = self.AI.Target;
	local weapon = self.EquippedItem;
	if weapon then
		self.ValianceMovesAIWasArmed = true;
	end
	
	if weapon and weapon:IsInGroup("Weapons - Mordhau Melee") then
		-- Sometimes kick instead of attacking
		if weapon:StringValueExists("Mordhau_AIAttackPhaseSetInput") then
			if self.ValianceKicking then
				weapon:RemoveStringValue("Mordhau_AIAttackPhaseSetInput");
			elseif target and IsAHuman(target) and not Shared.IsSwinging(self) and wantsToKick(self, SceneMan:ShortestDistance(self.Pos, target.Pos, SceneMan.SceneWrapsX).Magnitude) then
				weapon:RemoveStringValue("Mordhau_AIAttackPhaseSetInput");
				self.ValianceKickInput = true;
			end
		elseif target and MovableMan:ValidMO(target) then
			maybeFlourish(self, weapon, SceneMan:ShortestDistance(self.Pos, target.Pos, SceneMan.SceneWrapsX).Magnitude);
		end
		return;
	end
	
	-- Someone who never had a weapon and isn't out hunting is a bystander, or a target dummy, so leave them be
	if not self.ValianceMovesAIWasArmed and self.AIMode ~= Actor.AIMODE_BRAINHUNT then
		return;
	end
	
	-- With no weapon the usual AI doesn't look behind itself, so notice anyone standing this close
	if not weapon and not target then
		target = self.ValianceMovesAITarget;
		if self.ValianceMovesAILookTimer:IsPastSimMS(250) then
			self.ValianceMovesAILookTimer:Reset();
			target = findClosestEnemy(self, 80);
			self.ValianceMovesAITarget = target;
		end
	end
	if not target or not MovableMan:ValidMO(target) then
		return;
	end
	local dist = SceneMan:ShortestDistance(self.Pos, target.Pos, SceneMan.SceneWrapsX);
	local distance = dist.Magnitude;
	
	-- Get people with swords out of the face
	if weapon then
		if distance < self.ValianceMovesAIKickRange and self.ValianceMovesAITimer:IsPastSimMS(500) then
			self.ValianceMovesAITimer:Reset();
			self.ValianceKickInput = wantsToKick(self, distance);
		end
		return;
	end
	
	-- Nothing but fists
	if distance > 120 or self.EquippedBGItem or not (self.FGArm or self.BGArm) then
		return;
	end
	self.HFlipped = dist.X < 0;
	controller.AnalogAim = SceneMan:ShortestDistance(self.Pos + Vector(0, -6), target.Pos + Vector(0, -4), SceneMan.SceneWrapsX).Normalized;
	controller:SetState(Controller.BODY_CROUCH, false);
	controller:SetState(Controller.BODY_PRONE, false);
	controller:SetState(Controller.WEAPON_FIRE, false);
	self.AI.fire = false;
	
	local move = 0;
	if math.abs(dist.X) > 22 then
		move = dist.X;
	elseif math.abs(dist.X) < 14 then
		move = -dist.X;
	end
	controller:SetState(Controller.MOVE_RIGHT, move > 0);
	controller:SetState(Controller.MOVE_LEFT, move < 0);
	
	if distance < self.ValianceMovesAIKickRange then
		if target:NumberValueExists("Valiance_FistsPunching") and not self.ValianceFistsBusy and (target.UniqueID + math.floor(target.Age / 800)) % 10 < 6 * self.MeleeAI.skill then
			controller:SetState(Controller.WEAPON_RELOAD, true);
		elseif self.ValianceMovesAITimer:IsPastSimMS(400) then
			self.ValianceMovesAITimer:Reset();
			if wantsToKick(self, distance) then
				self.ValianceKickInput = true;
			end
		elseif distance < 32 then
			controller:SetState(Controller.WEAPON_FIRE, true);
		end
	end
end
