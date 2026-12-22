-- Teaches the computer to kick, and to fight when it has nothing in its hands.
-- Added by Moves.lua, because it has to come after MordhauMeleeAI, which decides everything else.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");

function Create(self)
	self.ValianceMovesAITimer = Timer();
	self.ValianceMovesAILookTimer = Timer();
	self.ValianceMovesAIKickRange = 40;
end

local function wantsToKick(self, distance)
	-- In percent
	local chance = 3 + 25 * self.MeleeAI.skill;
	return distance < self.ValianceMovesAIKickRange and RangeRand(0, 100) < chance and self.ValianceKickCooldownTimer:IsPastSimMS(self.ValianceKickCooldown);
end

function ThreadedUpdateAI(self)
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
			target = MovableMan:GetClosestEnemyActor(self.Team, self.Pos, 80, Vector());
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
