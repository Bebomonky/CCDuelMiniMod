-- Climbing up ledges: holding jump in front of a wall that isn't much taller than the head.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");
local LedgeGrab = {};

function LedgeGrab.Create(self)
	self.ValianceLedgeGrabbing = false;
	self.ValianceLedgePullTimer = Timer();
	self.ValianceLedgePullDuration = 700;
	self.ValianceLedgeHands = {};
	self.ValianceLedgeVaulting = false;
	self.ValianceLedgeVaultTimer = Timer();
	self.ValianceLedgeJumped = false;
	self.ValianceLedgeJumpTimer = Timer();
end

function LedgeGrab.ThreadedUpdate(self)
	local controller = self:GetController();
	self.ValianceLedgeInput = controller:IsState(Controller.BODY_JUMP) or controller:IsState(Controller.BODY_JUMPSTART);
	if self.ValianceLedgeInput then
		self.ValianceLedgeJumped = true;
		self.ValianceLedgeJumpTimer:Reset();
	end
	if self.ValianceLedgeGrabbing then
		Shared.StopFeet(controller);
		Shared.StopHands(controller);
	end
end

-- Where the body is at this point of the pull, from 0 to 1. It swings around the ledge and over it
local function getPos(self, factor)
	local offset = Vector(self.ValianceLedgeOffset.X, self.ValianceLedgeOffset.Y):RadRotate(-math.rad(135) * self.ValianceLedgeFlip * factor);
	return self.ValianceLedgePos + offset * (0.5 + (1 - math.sin(factor * math.pi))) / 1.5;
end

local function isSolid(pos)
	return SceneMan:GetTerrMatter(pos.X, pos.Y) ~= rte.airID;
end

-- Looks up the wall in front for its top. Returns true if there's one, and enough room above it
local function findLedge(self)
	local point = self.Pos + Vector(14 * self.FlipFactor, -1);
	local top;
	for i = 1, 14 do
		if not isSolid(point) then
			break;
		end
		if i == 14 then
			return false;
		end
		top = Vector(point.X, point.Y);
		point = point + Vector(0, -2);
	end
	if not top then
		return false;
	end
	
	self.ValianceLedgePos = top;
	self.ValianceLedgeFlip = self.FlipFactor;
	self.ValianceLedgeOffset = SceneMan:ShortestDistance(top, self.Pos, SceneMan.SceneWrapsX);
	for factor = 0.25, 1, 0.25 do
		local pos = getPos(self, factor);
		if isSolid(pos) or isSolid(pos + Vector(0, -10)) then
			return false;
		end
	end
	return true;
end

-- The game makes the arms of anyone who's off balance flail behind them, so the hands have to be held at the ledge.
-- A hand that's holding something keeps doing that
local function getFreeArms(self)
	return {not self.EquippedItem and self.FGArm or false, not self.EquippedBGItem and self.BGArm or false};
end

local function grabWithHands(self)
	self.ValianceLedgeHands = {};
	for i, arm in ipairs(getFreeArms(self)) do
		if arm then
			local offset = SceneMan:ShortestDistance(arm.JointPos, arm.HandPos, SceneMan.SceneWrapsX);
			-- As an angle and a length, where 0 is straight ahead and down is positive, so they swing to the front instead of through the body
			self.ValianceLedgeHands[i] = {moveSpeed = arm.MoveSpeed, angle = math.atan2(offset.Y, offset.X * self.ValianceLedgeFlip), length = offset.Magnitude};
			arm.MoveSpeed = 0;
		end
	end
end

local function holdWithHands(self)
	for i, arm in ipairs(getFreeArms(self)) do
		local hand = self.ValianceLedgeHands[i];
		if arm and hand then
			-- One a bit further in than the other
			local grip = self.ValianceLedgePos + Vector((i == 1 and 1 or 4) * self.ValianceLedgeFlip, -1);
			local offset = SceneMan:ShortestDistance(arm.JointPos, grip, SceneMan.SceneWrapsX);
			local length = math.max(arm.MaxLength * 0.5, math.min(offset.Magnitude, arm.MaxLength));
			local speed = math.min(TimerMan.DeltaTimeSecs * 20, 1);
			hand.angle = hand.angle + (math.atan2(offset.Y, offset.X * self.ValianceLedgeFlip) - hand.angle) * speed;
			hand.length = hand.length + (length - hand.length) * speed;
			local handOffset = Vector(math.cos(hand.angle) * hand.length * self.ValianceLedgeFlip, math.sin(hand.angle) * hand.length);
			arm.HandPos = arm.JointPos + handOffset;
			arm.RotAngle = handOffset.AbsRadAngle + (self.ValianceLedgeFlip < 0 and math.pi or 0);
		end
	end
end

local function letGo(self)
	self.ValianceLedgeGrabbing = false;
	self.ValianceLedgeVaulting = false;
	for i, arm in ipairs({self.FGArm or false, self.BGArm or false}) do
		if arm and self.ValianceLedgeHands[i] then
			arm.MoveSpeed = self.ValianceLedgeHands[i].moveSpeed;
			arm:ClearHandTargets();
		end
	end
	self.ValianceLedgeHands = {};
end

-- Looks for the edge of something low in front, that the hands can reach while jumping over it
local function findEdgeBelow(self)
	for x = 6, 16, 2 do
		for y = 2, 14, 2 do
			local point = self.Pos + Vector(x * self.FlipFactor, y);
			if isSolid(point) then
				-- The ground right before it has to be lower, or it's just a slope
				if y > 2 and not isSolid(point + Vector(-4 * self.FlipFactor, 6)) then
					return point;
				end
				break;
			end
		end
	end
end

-- Jumped high enough to get over without climbing. Only the hands do something here: they push off the edge on the way
local function updateVault(self)
	local free = self.Status == Actor.STABLE and self.Health > 0 and not self.ValianceRiding and not self.ValianceCrewing and not self.ValianceKicking and not self.ValianceCharging and not self.ValianceFistsBusy and not Shared.IsSwinging(self);
	if not self.ValianceLedgeVaulting then
		if not self.ValianceLedgeJumped then
			return;
		elseif self.ValianceLedgeJumpTimer:IsPastSimMS(1000) then
			self.ValianceLedgeJumped = false;
			return;
		end
		local edge = free and self.Vel.X * self.FlipFactor > 1 and findEdgeBelow(self);
		if edge then
			self.ValianceLedgeVaulting = true;
			self.ValianceLedgeVaultTimer:Reset();
			self.ValianceLedgePos = edge;
			self.ValianceLedgeFlip = self.FlipFactor;
			grabWithHands(self);
		end
	end
	if self.ValianceLedgeVaulting then
		local distance = SceneMan:ShortestDistance(self.Pos, self.ValianceLedgePos, SceneMan.SceneWrapsX);
		if not free or self.FlipFactor ~= self.ValianceLedgeFlip or distance.X * self.ValianceLedgeFlip < -10 or math.abs(distance.Y) > 18 or self.ValianceLedgeVaultTimer:IsPastSimMS(500) then
			letGo(self);
			-- Once for every jump
			self.ValianceLedgeJumped = false;
		else
			holdWithHands(self);
		end
	end
end

function LedgeGrab.Update(self)
	if not self.ValianceLedgeGrabbing then
		if self.ValianceLedgeInput and self.FGArm and self.BGArm and Shared.CanStart(self) and findLedge(self) then
			if self.ValianceLedgeVaulting then
				letGo(self);
			end
			self.ValianceLedgeGrabbing = true;
			self.ValianceLedgePullTimer:Reset();
			grabWithHands(self);
			self.ValianceAHumanFoleySounds.Crawl:Play(self.Pos);
			local kinds = CompliSoundTerrainIDs;
			local kind = kinds and kinds[SceneMan:GetTerrMatter(self.ValianceLedgePos.X, self.ValianceLedgePos.Y)] or "Concrete";
			local sounds = self.CompliSoundActorTerrainSounds.Crawl;
			(sounds[kind] or sounds.Concrete):Play(self.Pos);
			-- Lets go of the ground
			self.Status = Actor.UNSTABLE;
		else
			updateVault(self);
			return;
		end
	end
	
	-- Hit hard enough to lose grip
	if self.Health <= 0 or self.Status >= Actor.INACTIVE or not self.FGArm or not self.BGArm then
		letGo(self);
		return;
	end
	
	local factor = math.min(self.ValianceLedgePullTimer.ElapsedSimTimeMS / self.ValianceLedgePullDuration, 1);
	local lastPos = Vector(self.Pos.X, self.Pos.Y);
	self.HFlipped = self.ValianceLedgeFlip < 0;
	self.Pos = getPos(self, factor);
	self.Vel = Vector();
	self.AngularVel = 0;
	self.RotAngle = -math.rad(75) * self.ValianceLedgeFlip * (factor * 0.5 + math.sin(factor * math.pi)) * 0.66;
	
	holdWithHands(self);
	
	if factor >= 1 then
		letGo(self);
		self.Status = Actor.STABLE;
		self.Vel = SceneMan:ShortestDistance(lastPos, self.Pos, SceneMan.SceneWrapsX) / TimerMan.DeltaTimeSecs * 0.02;
	end
end

return LedgeGrab;
