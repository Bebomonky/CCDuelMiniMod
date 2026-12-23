-- How the computer rides: straight at people, swinging on the way past, then on for a bit, around, and back again.
-- Those with bows and guns keep their distance instead. Used by MovesAI.lua. The keys pressed here end up in Ride.lua.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");
local RideAI = {};

-- How far away guards look for somebody to ride at, and when everyone forgets about them again, in pixels. Those who are out hunting know from that far away
local SIGHT_RANGE, FORGET_RANGE = 450, 1400;
-- How far they ride on after passing somebody, to pick up speed on the way back
local MIN_RUN_UP, MAX_RUN_UP = 220, 380;
-- Someone much higher or lower can't be reached on a horse
local MAX_HEIGHT = 200;
-- How far from the horse's middle a swing hits people
local REACH = 40;
-- With a bow or a gun: too close, and far enough
local FLEE_RANGE, FAR_RANGE = 110, 350;
-- How far they walk to their own horse, and how close an enemy has to be to fight on foot instead
local HORSE_RANGE, DANGER_RANGE = 200, 150;
-- After getting off because the horse couldn't go any further, in ms
local ON_FOOT_TIME = 10000;

function RideAI.Create(self)
	self.ValianceRideAITimer = Timer();
	self.ValianceRideAIStuckTimer = Timer();
	self.ValianceRideAIFootTimer = Timer();
	self.ValianceRideAIFootTime = 0;
	self.ValianceRideAIDirection = 0;
	self.ValianceRideAIRunUp = MIN_RUN_UP;
	self.ValianceRideAITimesStuck = 0;
end

local function getOffset(self, mo)
	return SceneMan:ShortestDistance(self.Pos, mo.Pos, SceneMan.SceneWrapsX);
end

local function setDirection(controller, direction)
	controller:SetState(Controller.MOVE_RIGHT, direction > 0);
	controller:SetState(Controller.MOVE_LEFT, direction < 0);
end

-- Only their own team's horses. The ones that belong to nobody are left for the players
local function findOwnHorse(self)
	local closest, closestDistance = nil, HORSE_RANGE;
	for actor in MovableMan.Actors do
		if actor.Team == self.Team and actor.Health > 0 and actor:NumberValueExists("Valiance_Horse") and not actor:NumberValueExists("Valiance_HorseRider") then
			local offset = getOffset(self, actor);
			if math.abs(offset.Y) < 40 and offset.Magnitude < closestDistance then
				closest, closestDistance = actor, offset.Magnitude;
			end
		end
	end
	return closest, closestDistance;
end

-- On foot: gets on a horse of their own, if there's one around. Returns true while walking there
function RideAI.LookForHorse(self)
	if not self.ValianceRideAIFootTimer:IsPastSimMS(self.ValianceRideAIFootTime) or not Shared.CanStart(self) then
		self.ValianceRideAIHorse = nil;
		return false;
	end
	if self.ValianceRideAITimer:IsPastSimMS(250) then
		self.ValianceRideAITimer:Reset();
		local horse, distance = findOwnHorse(self);
		if horse and Shared.FindClosestEnemy(self, DANGER_RANGE) then
			horse = nil;
		end
		self.ValianceRideAIHorse = horse;
		if horse and distance < 30 then
			self.ValianceRideInput = true;
			self.ValianceRideOwnOnly = true;
		end
	end
	local horse = self.ValianceRideAIHorse;
	if not horse or not MovableMan:ValidMO(horse) then
		return false;
	end
	local offset = getOffset(self, horse);
	setDirection(self:GetController(), math.abs(offset.X) > 10 and offset.X or 0);
	return true;
end

local function isWorthChasing(self, mo)
	if not mo or not MovableMan:ValidMO(mo) or not IsActor(mo) or mo.Team == self.Team or Shared.IsFree(mo) or ToActor(mo).Health <= 0 then
		return false;
	end
	local offset = getOffset(self, mo);
	return math.abs(offset.X) < FORGET_RANGE and math.abs(offset.Y) < MAX_HEIGHT;
end

-- They keep going after the same one, or they'd forget about them as soon as they're past
local function findTarget(self)
	local target = self.ValianceRideAITarget;
	if not isWorthChasing(self, target) then
		target = self.AI.Target;
		if not isWorthChasing(self, target) then
			local isGuard = self.AIMode == Actor.AIMODE_SENTRY or self.AIMode == Actor.AIMODE_NONE;
			target = Shared.FindClosestEnemy(self, isGuard and SIGHT_RANGE or FORGET_RANGE);
			if not isWorthChasing(self, target) or isGuard and not Shared.CanSee(self, target) then
				target = nil;
			end
		end
		self.ValianceRideAITarget = target;
	end
	return target;
end

-- Turns back at walls and the edges of the map, and gets off if that keeps happening
local function updateStuck(self, controller)
	-- The horse keeps pushing at whatever is in the way, so only getting somewhere counts
	local progress = self.ValianceRideAILastPos and SceneMan:ShortestDistance(self.ValianceRideAILastPos, self.Pos, SceneMan.SceneWrapsX).X * self.ValianceRideAIDirection or 0;
	if self.ValianceRideAIDirection == 0 or not self.ValianceRideAILastPos or progress > 15 then
		self.ValianceRideAILastPos = Vector(self.Pos.X, self.Pos.Y);
		self.ValianceRideAIStuckTimer:Reset();
		if math.abs(self.Vel.X) > 6 then
			self.ValianceRideAITimesStuck = 0;
		end
	elseif self.ValianceRideAIStuckTimer:IsPastSimMS(3000) then
		self.ValianceRideAIStuckTimer:Reset();
		self.ValianceRideAILastPos = nil;
		self.ValianceRideAITimesStuck = self.ValianceRideAITimesStuck + 1;
		self.ValianceRideAIDirection = -self.ValianceRideAIDirection;
		if self.ValianceRideAITimesStuck >= 3 then
			self.ValianceRideAITimesStuck = 0;
			self.ValianceRideAIFootTimer:Reset();
			self.ValianceRideAIFootTime = ON_FOOT_TIME;
			self.ValianceRideInput = true;
		end
	elseif self.ValianceRideAIStuckTimer:IsPastSimMS(1500) then
		controller:SetState(Controller.BODY_JUMPSTART, true);
	end
end

local function chargeAt(self, target, controller, weapon)
	local offset = getOffset(self, target);
	local side = offset.X < 0 and -1 or 1;
	if self.ValianceRideAIDirection == 0 then
		self.ValianceRideAIDirection = side;
	end
	local direction = self.ValianceRideAIDirection;
	local ahead = offset.X * direction;
	if ahead < -self.ValianceRideAIRunUp then
		self.ValianceRideAIDirection = -direction;
		self.ValianceRideAIRunUp = RangeRand(MIN_RUN_UP, MAX_RUN_UP);
	end
	setDirection(controller, self.ValianceRideAIDirection);
	
	-- The usual attacks are for fighting on foot
	weapon:RemoveStringValue("Mordhau_AIAttackPhaseSetInput");
	if ahead < 0 then
		return;
	end
	-- No blocking on the way there, or the swing would never come
	weapon:RemoveNumberValue("Mordhau_AIBlockInput");
	controller:SetState(Controller.WEAPON_RELOAD, false);
	if weapon:NumberValueExists("Valiance_HorseSwingTime") and not Shared.IsSwinging(self) then
		-- Start in time for it to come down right when they get there
		local closing = math.max((self.Vel.X - target.Vel.X) * direction, 0) * GetPPM();
		if ahead - REACH < closing * weapon:GetNumberValue("Valiance_HorseSwingTime") / 1000 then
			weapon:SetStringValue("Mordhau_AIAttackPhaseSetInput", "Horse Swing PhaseSet");
		end
	end
end

local function keepDistance(self, target, controller)
	local offset = getOffset(self, target);
	local distance = math.abs(offset.X);
	local side = offset.X < 0 and -1 or 1;
	if distance < FLEE_RANGE and self.ValianceRideAIDirection == 0 then
		self.ValianceRideAIDirection = -side;
	elseif self.ValianceRideAIDirection ~= 0 and distance > FAR_RANGE then
		self.ValianceRideAIDirection = 0;
	end
	local direction = self.ValianceRideAIDirection;
	-- The horse has to turn around before they can shoot back
	if direction == 0 and self.FlipFactor ~= side then
		direction = side;
	end
	setDirection(controller, direction);
end

-- In the saddle
function RideAI.Think(self)
	local controller = self:GetController();
	local weapon = self.EquippedItem;
	local target = findTarget(self);
	if not target then
		self.ValianceRideAIDirection = 0;
		self.ValianceRideAIStuckTimer:Reset();
		return;
	end
	if not weapon then
		-- There's not much to do up here without one
		if math.abs(getOffset(self, target).X) < DANGER_RANGE then
			self.ValianceRideAIFootTimer:Reset();
			self.ValianceRideAIFootTime = ON_FOOT_TIME;
			self.ValianceRideInput = true;
		end
	elseif weapon:IsInGroup("Weapons - Mordhau Melee") then
		chargeAt(self, target, controller, weapon);
		updateStuck(self, controller);
	else
		keepDistance(self, target, controller);
		updateStuck(self, controller);
	end
end

return RideAI;
