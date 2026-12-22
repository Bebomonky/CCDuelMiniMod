-- How the horse stands and moves. The body hangs between two points, one over the back legs and one over the front ones.
-- Every leg looks for the ground below its point and pushes the point up like a spring, and the rest of the body is posed around that.
-- From Mordhau. Leg math by SunoMikey.
local Tail = require("Actors/Vehicles/Horse/Tail");
local Body = {};

local BACK, FRONT = 1, 2;
local LEGS = {"FG", "BG"};
local PARTS = {
	[BACK] = {name = "Horse Leg Back ", thigh = 8.5, shin = 7.5},
	[FRONT] = {name = "Horse Leg Front ", thigh = 10, shin = 7}
};
local HOOF_LENGTH = 2;
local LEG_LENGTH = 18;

-- One step, as where the hoof goes relative to the hip
local STEP = {{0, 7}, {8, 7}, {11, 10}, {6, 12}, {-4, 12}, {-11, 11}};
local STEP_SCALE = 16.5 / Vector(11, 11).Magnitude;

-- maxSpeed, time: how fast it has to go before changing up from here, and how long it has to have been in this gait.
-- target, accel: the speed it tries to reach, and how quickly.
-- legOffset, setOffset: how far apart in the step the two legs of a pair, and the front and back pair, are.
local GAITS = {
	{name = "Idle",		maxSpeed = 0,	time = 0,			accel = 1.5,	target = 4,		stepSpeed = 1,		legOffset = 0.5,	setOffset = 0.25},
	{name = "Walk",		maxSpeed = 2,	time = 1500,		accel = 1.5,	target = 4,		stepSpeed = 1,		legOffset = 0.5,	setOffset = 0.25},
	{name = "Trot",		maxSpeed = 7,	time = 1000,		accel = 0.75,	target = 8,		stepSpeed = 0.85,	legOffset = 0.5,	setOffset = 0.5},
	{name = "Canter",	maxSpeed = 13,	time = 2000,		accel = 0.3,	target = 16,	stepSpeed = 0.65,	legOffset = 0.3,	setOffset = 0.95},
	{name = "Gallop",	maxSpeed = nil,	time = nil,			accel = 0.15,	target = 30,	stepSpeed = 0.575,	legOffset = 0.1,	setOffset = 1.2}
};
local CANTER, GALLOP = 4, 5;

-- How far the two points can get from the middle of the body
local POINT_DISTANCE = 11;
local MIN_DISTANCE, MAX_DISTANCE = 10, 13;
local MIN_WIDTH, MAX_HEIGHT = 8, 5;
local POINT_RADIUS, DEAD_POINT_RADIUS = 11.7, 7;

-- How hard each end jumps
local JUMP_BACK, JUMP_FRONT = 6, 18;
local MAX_LIFT_SPEED = 7;
-- How far above the middle of the body a wall can go before it's too tall
local CLIMB_HEIGHT = 30;

local GROUND = {[9] = "Dirt", [10] = "Dirt", [11] = "Dirt", [128] = "Dirt", [6] = "Sand", [8] = "Sand"};

-- Remembers where every part is, by name
local function findParts(self, mo)
	for part in mo.Attachables do
		self.HorsePartIDs[part.PresetName] = part.UniqueID;
		findParts(self, part);
	end
end

local function getPart(self, name)
	local part = self.HorsePartIDs[name] and MovableMan:FindObjectByUniqueID(self.HorsePartIDs[name]);
	if part and part:GetRootParent().UniqueID == self.UniqueID then
		return ToAttachable(part);
	end
	return nil;
end
Body.GetPart = getPart;

function Body.Create(self)
	self.HorsePartIDs = {};
	findParts(self, self);
	
	-- Left and right, no matter which way it's facing
	self.HorsePoints = {};
	for i = 1, 2 do
		self.HorsePoints[i] = {pos = self.Pos + Vector(POINT_DISTANCE * (i * 2 - 3), 0), vel = Vector(self.Vel.X, self.Vel.Y)};
	end
	self.HorseVel = Vector(self.Vel.X, self.Vel.Y);
	self.HorseSlope = 0;
	
	self.HorseGait = 1;
	self.HorseGaitTimer = Timer();
	self.HorseStep = 0;
	self.HorseStepped = {false, false, false, false};
	self.HorseDirection = 0;
	-- How fast it's really going, and not just trying to
	self.HorseProgress = 0;
	
	self.HorseInAir = false;
	self.HorseJumping = false;
	self.HorseJumpTimer = Timer();
	self.HorseJumpDelay = 1000;
	
	self.HorseDead = false;
	self.HorseDeathStagger = 0;
	self.HorseDeathTimer = Timer();
	
	Tail.Create(self);
	
	self.HorseJumpSound = CreateSoundContainer("Horse Gear Jump", "Valiance.rte");
	self.HorseLandSound = CreateSoundContainer("Horse Gear Land", "Valiance.rte");
	self.HorseMountingSound = CreateSoundContainer("Horse Gear Mounting", "Valiance.rte");
	self.HorseMountGrabSound = CreateSoundContainer("Horse Gear MountGrab", "Valiance.rte");
	self.HorseDeathFallSound = CreateSoundContainer("Horse Gear DeathFall", "Valiance.rte");
	self.HorseHoofSounds, self.HorseCanterSounds = {}, {};
	for _, ground in ipairs({"Dirt", "Sand", "Stone"}) do
		self.HorseHoofSounds[ground] = CreateSoundContainer("Horse HoofStep " .. ground, "Valiance.rte");
		self.HorseCanterSounds[ground] = CreateSoundContainer("Horse CanterMix " .. ground, "Valiance.rte");
	end
	-- These two loop all the time, and only get louder and quieter
	self.HorseJingleSound = CreateSoundContainer("Horse Gear Jingle", "Valiance.rte");
	self.HorseCreakSound = CreateSoundContainer("Horse Gear SaddleCreak", "Valiance.rte");
	for _, sound in ipairs({self.HorseJingleSound, self.HorseCreakSound}) do
		sound.Volume = 0;
		sound:Play(self.Pos);
	end
end

local function getStepOffset(factor)
	local position = factor * #STEP;
	local index = math.min(math.floor(position), #STEP - 1) + 1;
	local from, to = STEP[index], STEP[index % #STEP + 1];
	local fraction = position - (index - 1);
	return (from[1] + (to[1] - from[1]) * fraction) * STEP_SCALE, (from[2] + (to[2] - from[2]) * fraction) * STEP_SCALE;
end

-- The angles of the thigh and shin that put the hoof this far from the hip
local function getLegAngles(thigh, shin, length)
	length = math.min(length, thigh + shin - 0.001);
	local bend = math.acos(math.max(-1, math.min(1, (length * length - thigh * thigh - shin * shin) / (2 * thigh * shin))));
	return -math.atan2(shin * math.sin(bend), thigh + shin * math.cos(bend)), bend;
end

-- It can only go up as fast as it's getting ahead, or it would climb straight up cliffs
local function lift(self, point, amount)
	if amount <= 0 then
		point.vel.Y = point.vel.Y - amount;
	elseif point.vel.Y > -self.HorseMaxLift then
		point.vel.Y = math.max(point.vel.Y - amount, -self.HorseMaxLift);
	end
end

-- Keeps the body from sinking into the ground and walls
local function pushOut(self, point, dt)
	local radius = self.HorseDead and DEAD_POINT_RADIUS or POINT_RADIUS;
	local isTouching = false;
	local turn = (self.UniqueID % 20) * math.pi * 0.1 + self.Age * 0.1;
	for i = 1, 6 do
		local direction = Vector(1, 0):RadRotate(math.pi * i / 3 + turn);
		local probe = point.pos + direction * radius;
		if SceneMan:GetTerrMatter(probe.X, probe.Y) ~= rte.airID then
			point.pos = point.pos - direction * dt * 60;
			point.vel.X = point.vel.X - direction.X * dt * 20;
			lift(self, point, direction.Y * dt * 20);
			isTouching = true;
		end
	end
	if self.HorseDead and isTouching then
		point.vel = point.vel / (1 + dt * 15);
	end
end

-- Low walls get climbed, but it can't get into anything taller
local function isTallWall(x, y)
	return SceneMan:GetTerrMatter(x, y) ~= rte.airID and SceneMan:GetTerrMatter(x, y - CLIMB_HEIGHT) ~= rte.airID;
end

local function move(point, dt)
	local offset = point.vel * dt * GetPPM();
	local ahead = Vector(point.pos.X + offset.X, point.pos.Y);
	SceneMan:WrapPosition(ahead);
	if isTallWall(ahead.X, ahead.Y) and not isTallWall(point.pos.X, point.pos.Y) then
		offset.X = 0;
		point.vel.X = 0;
	end
	point.pos = point.pos + offset;
	SceneMan:WrapPosition(point.pos);
end

-- There's no ground past the edges, so nothing else would stop it there
local function stayOnMap(point)
	if not SceneMan.SceneWrapsX then
		local x = math.max(MAX_DISTANCE * 2, math.min(point.pos.X, SceneMan.SceneWidth - MAX_DISTANCE * 2));
		if x ~= point.pos.X then
			point.pos.X = x;
			point.vel.X = 0;
		end
	end
end

local function playStepSound(self, set, leg, groundID)
	local ground = GROUND[groundID] or "Stone";
	if self.HorseGait ~= CANTER then
		local sound = self.HorseHoofSounds[ground];
		sound.Volume = 0.5 * RangeRand(0.9, 1);
		sound:Play(self.Pos);
	elseif set == 1 and leg == 1 then
		self.HorseCanterSounds[ground]:Play(self.Pos);
	end
end

-- Moves one leg along its step, pushes its point up if it's standing on something, and returns how to pose it
local function updateLeg(self, set, leg, gait, fade, jump, dt)
	local point = self.HorsePoints[set];
	local isBack = (set == 1) ~= self.HFlipped;
	
	local factor = (self.HorseStep + (leg - 1) * gait.legOffset + (set - 1) * gait.setOffset) % 1;
	local x, y = getStepOffset(factor);
	local moving = math.min(math.abs(point.vel.X / 2), 1);
	x = x * self.FlipFactor * 0.75 * moving * (1 + (self.HorseGait - 1 + fade) * 0.1);
	y = (y * 3 - 35) * 0.65 * moving;
	
	local ray = Vector(x + (isBack and -4 * self.FlipFactor or 0), y + LEG_LENGTH + (isBack and 0 or 1));
	local hip = point.pos + Vector(leg * 4 - 6, 5);
	local hitPos = Vector();
	local onGround = SceneMan:CastStrengthRay(hip, ray, 15, hitPos, 0, 0, SceneMan.SceneWrapsX);
	local length = ray.Magnitude;
	
	if onGround then
		local fullLength = length;
		length = SceneMan:ShortestDistance(hip, hitPos, SceneMan.SceneWrapsX).Magnitude;
		
		if self.HorseJumping or self.HorseInAir then
			self.HorseInAir = false;
			if self.HorseJumpTimer:IsPastSimMS(350) then
				self.HorseJumping = false;
				self.HorseLandSound:Play(self.Pos);
			elseif self.HorseJumpTimer:IsPastSimMS(150) then
				self.HorseJumping = false;
			end
		end
		
		if self.HorseDirection == 0 then
			point.vel.X = point.vel.X / (1 + dt * 2);
		else
			point.vel.X = (point.vel.X + self.HorseDirection * gait.target * gait.accel * dt) / (1 + gait.accel * dt);
		end
		
		-- Both ends leave the ground together, the front harder
		if jump and self.HorseJumpTimer:IsPastSimMS(self.HorseJumpDelay) then
			self.HorseJumping = true;
			self.HorseJumpTimer:Reset();
			self.HorseJumpSound:Play(self.Pos);
			for i, other in ipairs(self.HorsePoints) do
				other.vel.Y = other.vel.Y - ((i == 1) ~= self.HFlipped and JUMP_BACK or JUMP_FRONT);
			end
		end
		
		if not self.HorseDead then
			local push = 0.5 + (self.HorseGait - 1) * 0.025;
			lift(self, point, math.sqrt(math.max(1 - length / fullLength, 0.01)) * 80 * dt * push);
			point.vel.Y = point.vel.Y / (1 + dt * (point.vel.Y > 0 and 25 or 5) * push);
		end
	end
	
	-- The hoof comes down in the middle of the step
	local index = leg + (set - 1) * 2;
	local sinceStep = (factor - 0.5) % 1;
	if not self.HorseStepped[index] and sinceStep < 0.06 then
		self.HorseStepped[index] = true;
		if onGround and self.HorseDirection ~= 0 then
			playStepSound(self, set, leg, SceneMan:GetTerrMatter(hitPos.X, hitPos.Y));
		end
	elseif self.HorseStepped[index] and sinceStep > 0.12 then
		self.HorseStepped[index] = false;
	end
	
	return {length = length, angle = ray.AbsRadAngle, onGround = onGround};
end

-- Keeps the two points at the right distance from each other, and slowly pulls them back if they aren't
local function pullTogether(self, dt)
	for i, point in ipairs(self.HorsePoints) do
		local offset = SceneMan:ShortestDistance(self.Pos, point.pos, SceneMan.SceneWrapsX);
		local target = Vector(offset.X, offset.Y):SetMagnitude(math.max(MIN_DISTANCE, math.min(offset.Magnitude, MAX_DISTANCE)));
		target.Y = math.max(-MAX_HEIGHT, math.min(target.Y, MAX_HEIGHT));
		if i == 1 then
			target.X = math.min(target.X, -MIN_WIDTH);
		else
			target.X = math.max(target.X, MIN_WIDTH);
		end
		local pull = (target - offset) * dt * 15;
		point.pos = point.pos + pull;
		point.vel = point.vel + pull;
	end
end

local function poseLegs(self, set, legs)
	local isBack = (set == 1) ~= self.HFlipped;
	local parts = PARTS[isBack and BACK or FRONT];
	local bodyPart = getPart(self, isBack and "Horse Torso Butt" or "Horse Torso Front");
	if not bodyPart then
		return;
	end
	local bodyAngle = self.RotAngle + bodyPart.InheritedRotAngleOffset * self.FlipFactor;
	for leg, pose in ipairs(legs) do
		-- The one on the near side stays there when it turns around
		local side = LEGS[self.HFlipped and 3 - leg or leg];
		local thigh = getPart(self, parts.name .. "Thigh " .. side);
		local shin = getPart(self, parts.name .. "Shin " .. side);
		local hoof = getPart(self, parts.name .. "Hoof " .. side);
		if thigh and shin then
			-- Back knees bend forwards and front ones backwards
			local bendSide = isBack and 1 or -1;
			local thighAngle, shinAngle = getLegAngles(parts.thigh, parts.shin, math.max(pose.length - HOOF_LENGTH, 1) + 0.1);
			thighAngle, shinAngle = thighAngle * bendSide, shinAngle * bendSide;
			thigh.InheritedRotAngleOffset = (pose.angle - bodyAngle) * self.FlipFactor + thighAngle + (self.HFlipped and math.pi or 0);
			shin.InheritedRotAngleOffset = shinAngle;
			if hoof then
				hoof.InheritedRotAngleOffset = pose.onGround and -(thighAngle + shinAngle) or (isBack and -shinAngle or 0);
			end
		end
	end
end

local function poseBody(self)
	local butt, front = getPart(self, "Horse Torso Butt"), getPart(self, "Horse Torso Front");
	local bend = self.HorseSlope * 0.5 * self.FlipFactor;
	if butt then
		butt.InheritedRotAngleOffset = -bend;
	end
	if front then
		front.InheritedRotAngleOffset = bend;
	end
	if self.Health > 0 and not (butt and front) then
		self.Health = 0;
	end
	
	-- The neck and head are never quite still
	local neck, head = getPart(self, "Horse Neck"), getPart(self, "Horse Head");
	local id = self.UniqueID;
	if neck then
		local time = self.Age / 2000 * math.pi;
		local sway = 0.6 * (math.sin(time + id * 1.15) * 0.07 + math.sin(time * 0.5 + id * 1.55) * 0.045 + math.sin(time * 0.25 + id * 0.25) * 0.04 + math.sin(time * 1.75 + id * 0.15) * 0.01);
		neck.InheritedRotAngleOffset = -bend - math.abs(sway);
		if head then
			time = self.Age / 3000 * math.pi;
			sway = 0.6 * (math.sin(time + id * 0.2) * 0.06 + math.sin(time * 0.5 + id * 0.5) * 0.05 + math.sin(time * 0.25 + id) * 0.035 + math.sin(time * 1.75 + id * 2.5) * 0.015);
			head.InheritedRotAngleOffset = neck.InheritedRotAngleOffset + sway;
		end
	end
end

local function updateGait(self)
	if self.HorseDirection == 0 then
		self.HorseGait = 1;
		self.HorseGaitTimer:Reset();
		return;
	end
	local gait = GAITS[self.HorseGait];
	if gait.maxSpeed and math.abs(self.HorseVel.X) > gait.maxSpeed and self.HorseGaitTimer:IsPastSimMS(gait.time) then
		self.HorseGait = self.HorseGait + 1;
		self.HorseGaitTimer:Reset();
	elseif self.HorseGait > 2 and math.abs(self.HorseVel.X) < GAITS[self.HorseGait - 1].maxSpeed * 0.5 then
		-- Something's in the way
		self.HorseGait = self.HorseGait - 1;
		self.HorseGaitTimer:Reset();
	end
end

local function updateGearSounds(self, dt)
	local jingle, creak = self.HorseJingleSound, self.HorseCreakSound;
	local speed = self.HorseVel.Magnitude;
	if self.HorseGait == GALLOP then
		jingle.Volume = 1;
		creak.Volume = math.max(0, math.min(speed / 30 - 0.6, 0.2));
	elseif self.HorseGait == CANTER then
		jingle.Volume = math.min(speed / 13, 0.4);
		creak.Volume = 0;
	else
		jingle.Volume = math.max(0, jingle.Volume - 0.5 * dt);
		creak.Volume = math.max(0, creak.Volume - 0.5 * dt);
	end
	for _, sound in ipairs({jingle, creak, self.HorseJumpSound, self.HorseLandSound, self.HorseMountingSound, self.HorseMountGrabSound}) do
		sound.Pos = self.Pos;
	end
end

function Body.Update(self, direction, jump)
	local dt = TimerMan.DeltaTimeSecs;
	
	if self.Health <= 0 then
		direction, jump = 0, false;
		if not self.HorseDead then
			self.HorseDead = true;
			self.HorseDeathTimer:Reset();
		end
		self.HorseDeathStagger = math.min(self.HorseDeathStagger + dt * 1.25, 1);
		-- The legs give way first, and it only becomes part of the ground once it's lying on it
		self.ToSettle = self.HorseDeathStagger >= 1 and (self.HorseVel.Magnitude < 1 and self.HorseDeathTimer:IsPastSimMS(1200) or self.HorseDeathTimer:IsPastSimMS(6000));
	end
	self.HorseDirection = direction;
	self.HorseMaxLift = direction == 0 and MAX_LIFT_SPEED or math.min(self.HorseProgress * 1.5 + 0.3, MAX_LIFT_SPEED);
	if self.HorseVel.Y > 10 then
		self.HorseInAir = true;
	end
	
	local gait = GAITS[self.HorseGait];
	local lastGait, nextGait = GAITS[math.max(self.HorseGait - 1, 1)], GAITS[math.min(self.HorseGait + 1, #GAITS)];
	-- Goes from 0 to 1 as it gets ready to change up
	local fade = 0;
	if self.HorseGait > 1 and gait.maxSpeed then
		fade = self.HorseGaitTimer.ElapsedSimTimeMS / gait.time * math.max(math.abs(self.HorseVel.X) - lastGait.maxSpeed, 0) / gait.maxSpeed;
		fade = math.min(fade, 1) ^ 4;
	end
	
	-- Things that hit the horse only change its own velocity
	local knockback = self.Vel * 0.5;
	local legs = {{}, {}};
	for set, point in ipairs(self.HorsePoints) do
		point.vel = point.vel + SceneMan.GlobalAcc * dt + knockback;
		move(point, dt);
		stayOnMap(point);
		
		pushOut(self, point, dt);
		for leg = 1, 2 do
			legs[set][leg] = updateLeg(self, set, leg, gait, fade, jump, dt);
		end
	end
	self.Vel = Vector();
	
	local left, right = self.HorsePoints[1], self.HorsePoints[2];
	self.HorseVel = (left.vel + right.vel) * 0.5;
	local stepSpeed = gait.stepSpeed * (1 - fade) + nextGait.stepSpeed * fade;
	self.HorseStep = (self.HorseStep + self.HorseVel.X * self.FlipFactor * dt * 0.28 * stepSpeed) % 1;
	updateGait(self);
	
	local pos = left.pos + SceneMan:ShortestDistance(left.pos, right.pos, SceneMan.SceneWrapsX) * 0.5;
	SceneMan:WrapPosition(pos);
	local progress = math.abs(SceneMan:ShortestDistance(self.Pos, pos, SceneMan.SceneWrapsX).X) / GetPPM() / dt;
	self.HorseProgress = self.HorseProgress + (progress - self.HorseProgress) * math.min(dt * 5, 1);
	self.Pos = pos;
	pullTogether(self, dt);
	local across = SceneMan:ShortestDistance(left.pos, right.pos, SceneMan.SceneWrapsX);
	-- Up is negative, and so is turning clockwise
	self.HorseSlope = math.atan2(-across.Y, across.X);
	self.RotAngle = self.HorseSlope;
	self.AngularVel = 0;
	
	poseBody(self);
	Tail.Update(self, getPart, dt);
	for set = 1, 2 do
		poseLegs(self, set, legs[set]);
	end
	updateGearSounds(self, dt);
end

function Body.OnCollideWithTerrain(self)
	if self.HorseDead and not self.HorseDeathFallPlayed then
		self.HorseDeathFallPlayed = true;
		self.HorseDeathFallSound:Play(self.Pos);
	end
end

function Body.Destroy(self)
	self.HorseJingleSound:Stop(-1);
	self.HorseCreakSound:Stop(-1);
end

return Body;
