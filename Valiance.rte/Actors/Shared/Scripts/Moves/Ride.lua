-- Riding a horse: the Pick Up key gets on when there's nothing to pick up, and off again.
-- The horse does the moving and carries the rider, see Actors/Vehicles/Horse. This passes on what the rider wants it to do.
local View = require("Scripts/Modules/View");
local Shared = require("Actors/Shared/Scripts/Moves/Shared");
local Ride = {};

local REACH = 35;
-- The part of the way the camera covers on every update
local CAMERA_SMOOTHING = 0.1;
local CAMERA_SLACK = 10;
-- They take a moment to answer the horse, in ms
local LINE_DELAY = 1500;

function Ride.Create(self)
	self.ValianceRiding = false;
	self.ValianceRideInput = false;
	self.ValianceRideSearchTimer = Timer();
	self.ValianceRideSearchDelay = 250;
	self.ValianceRideDirectionTimer = Timer();
	self.ValianceRideLine = nil;
	self.ValianceRideLineTimer = Timer();
end

-- Not everyone has lines for this. These also come from the horse, see its Voice.lua
local function sayLater(self, line)
	self.ValianceRideLine = line;
	self.ValianceRideLineTimer:Reset();
end

function Ride.OnMessage(self, message, line)
	if message == "Valiance_RiderLine" then
		sayLater(self, line);
	end
end

function Ride.ThreadedUpdate(self)
	local controller = self:GetController();
	if controller:IsState(Controller.WEAPON_PICKUP) and (self.ValianceRiding or not self.ItemInReach) then
		self.ValianceRideInput = true;
		controller:SetState(Controller.WEAPON_PICKUP, false);
	end
	if not self.ValianceRiding then
		return;
	end
	
	local horse = MovableMan:FindObjectByUniqueID(self:GetNumberValue("Valiance_RidingHorse"));
	if horse and IsActor(horse) then
		Shared.AimForward(controller, ToActor(horse).FlipFactor);
	end
	
	local direction = (controller:IsState(Controller.MOVE_RIGHT) and 1 or 0) - (controller:IsState(Controller.MOVE_LEFT) and 1 or 0);
	if direction ~= 0 then
		self.ValianceRideDirectionTimer:Reset();
	end
	-- The computer doesn't decide where to go on every update
	if direction ~= 0 or self:IsPlayerControlled() or self.ValianceRideDirectionTimer:IsPastSimMS(50) then
		self:SetNumberValue("Valiance_RideDirection", direction);
	end
	if controller:IsState(Controller.BODY_JUMPSTART) then
		self:SetNumberValue("Valiance_RideJump", 1);
	else
		self:RemoveNumberValue("Valiance_RideJump");
	end
	for _, state in ipairs({Controller.MOVE_LEFT, Controller.MOVE_RIGHT, Controller.MOVE_UP, Controller.MOVE_DOWN, Controller.MOVE_FAST,
		Controller.BODY_JUMP, Controller.BODY_JUMPSTART, Controller.BODY_CROUCH, Controller.BODY_WALKCROUCH, Controller.BODY_PRONE}) do
		controller:SetState(state, false);
	end
end

-- ownOnly leaves out the horses that belong to nobody
local function findHorse(self, ownOnly)
	local closest, closestDistance = nil, REACH;
	for actor in MovableMan.Actors do
		if (actor.Team == self.Team or actor.Team == Activity.NOTEAM and not ownOnly) and actor.Health > 0 and actor:NumberValueExists("Valiance_Horse") and not actor:NumberValueExists("Valiance_HorseRider") then
			local distance = SceneMan:ShortestDistance(self.Pos, actor.Pos, SceneMan.SceneWrapsX).Magnitude;
			if distance < closestDistance then
				closest, closestDistance = actor, distance;
			end
		end
	end
	return closest;
end

local function getOn(self, horse)
	self.ValianceRiding = true;
	self:SetNumberValue("Valiance_RidingHorse", horse.UniqueID);
	horse:SetNumberValue("Valiance_HorseRider", self.UniqueID);
	self:SetNumberValue("Valiance_RideDirection", 0);
	
	-- Otherwise a gallop would be enough to knock them off balance
	self.ValianceRideStableVel = self:GetStableVelocityThreshold();
	self:SetStableVelocityThreshold(60, 60);
	self.LimbPushForcesAndCollisionsDisabled = true;
	self:SetWhichMOToNotHit(horse, -1);
	
	if math.random(1, 100) <= 70 then
		self:SendMessage("Valiance_Say", {line = "HorseMount", priority = 4});
	end
end

local function getOff(self, horse)
	self.ValianceRiding = false;
	self.ValianceRideCamera = nil;
	self:RemoveNumberValue("Valiance_RidingHorse");
	self:RemoveNumberValue("Valiance_RideDirection");
	self:RemoveNumberValue("Valiance_RideJump");
	
	self:SetStableVelocityThreshold(self.ValianceRideStableVel);
	self.LimbPushForcesAndCollisionsDisabled = false;
	if self.BGLeg then
		self.BGLeg.Scale = 1;
		if self.BGLeg.Foot then
			self.BGLeg.Foot.Scale = 1;
		end
	end
	if horse and horse.Health <= 0 and math.random(1, 100) <= 50 then
		sayLater(self, "HorseDeath");
	end
	if horse then
		-- Enough to slide down its side
		self:SetWhichMOToNotHit(horse, 1000);
		if horse.Health <= 0 and self.Status == Actor.STABLE then
			self.Status = Actor.UNSTABLE;
		end
	end
end

-- The far leg is behind the horse, and the near one stays in the stirrup
local function poseLegs(self, horse)
	local farLeg, nearLeg = self.BGLeg, self.FGLeg;
	if farLeg then
		farLeg.Scale = 0;
		if farLeg.Foot then
			farLeg.Foot.Scale = 0;
		end
	end
	if nearLeg then
		nearLeg.RotAngle = self.RotAngle - math.rad(65) * self.FlipFactor;
		nearLeg.Frame = math.floor((nearLeg.FrameCount - 1) * 0.5);
		nearLeg.Pos = self.Pos + Vector(nearLeg.ParentOffset.X * self.FlipFactor, nearLeg.ParentOffset.Y):RadRotate(self.RotAngle)
			- Vector(nearLeg.JointOffset.X * self.FlipFactor, nearLeg.JointOffset.Y):RadRotate(nearLeg.RotAngle);
		local foot = nearLeg.Foot;
		if foot then
			foot.RotAngle = self.RotAngle;
			foot.Pos = nearLeg.Pos + Vector(foot.ParentOffset.X * self.FlipFactor * 0.6, foot.ParentOffset.Y):RadRotate(nearLeg.RotAngle)
				- Vector(foot.JointOffset.X * self.FlipFactor, foot.JointOffset.Y):RadRotate(foot.RotAngle);
		end
	end
end

-- Small changes don't move the view at all, or every step the horse takes would shake it
local function glide(from, to)
	local distance = to - from;
	if math.abs(distance) <= CAMERA_SLACK then
		return from;
	end
	return from + (distance - (distance > 0 and CAMERA_SLACK or -CAMERA_SLACK)) * CAMERA_SMOOTHING;
end

-- The game's own camera doesn't move in step with the world, which makes something as fast as a horse look blurry.
-- So move it together with the horse, and only glide the rest of the way.
-- Matches have a camera of their own that already does this, see CenterCameras in Gameplay.lua.
local function followWithCamera(self, horse)
	local activity = ActivityMan:GetActivity();
	local player = self:GetController().Player;
	if not self:IsPlayerControlled() or self:NumberValueExists("Valiance_HasCamera") or activity:GetViewState(player) ~= Activity.NORMAL then
		self.ValianceRideCamera = nil;
		return;
	end
	local screen = activity:ScreenOfPlayer(player);
	local lookAhead = SceneMan:ShortestDistance(horse.Pos, self.ViewPoint, SceneMan.SceneWrapsX);
	local camera = self.ValianceRideCamera;
	if not camera then
		-- Start from wherever the view is now
		local middle = CameraMan:GetOffset(screen) + Vector(FrameMan.PlayerScreenWidth, FrameMan.PlayerScreenHeight) * 0.5;
		camera = {x = SceneMan:ShortestDistance(horse.Pos, middle, SceneMan.SceneWrapsX).X, y = middle.Y};
		self.ValianceRideCamera = camera;
	end
	camera.x = glide(camera.x, lookAhead.X);
	camera.y = glide(camera.y, horse.Pos.Y + lookAhead.Y);
	local target = Vector(math.floor(horse.Pos.X) + math.floor(camera.x + 0.5), math.floor(camera.y + 0.5));
	camera.target = View.Set(screen, target, camera.target);
end

function Ride.Update(self)
	local input, ownOnly = self.ValianceRideInput, self.ValianceRideOwnOnly;
	self.ValianceRideInput, self.ValianceRideOwnOnly = false, false;
	
	if self.ValianceRideLine and self.ValianceRideLineTimer:IsPastSimMS(LINE_DELAY) then
		self:SendMessage("Valiance_Say", {line = self.ValianceRideLine, priority = 4});
		self.ValianceRideLine = nil;
	end
	
	if self.ValianceRiding then
		local horse = MovableMan:FindObjectByUniqueID(self:GetNumberValue("Valiance_RidingHorse"));
		horse = horse and IsActor(horse) and ToActor(horse) or nil;
		if not horse or horse.Health <= 0 or self.Health <= 0 or self.Status ~= Actor.STABLE or input then
			getOff(self, horse);
		else
			poseLegs(self, horse);
			followWithCamera(self, horse);
		end
		return;
	end
	
	local canRide = self.Status == Actor.STABLE and self.Health > 0 and not self.ValianceCrewing and not self.ValianceKicking and not self.ValianceCharging and not self.ValianceLedgeGrabbing;
	if not canRide then
		self.ValianceHorseInReach = false;
		return;
	end
	if input then
		local horse = findHorse(self, ownOnly);
		if horse then
			getOn(self, horse);
		end
	elseif self:IsPlayerControlled() then
		if self.ValianceRideSearchTimer:IsPastSimMS(self.ValianceRideSearchDelay) then
			self.ValianceRideSearchTimer:Reset();
			self.ValianceHorseInReach = not self.ItemInReach and findHorse(self) ~= nil;
		end
		if self.ValianceHorseInReach then
			local screen = ActivityMan:GetActivity():ScreenOfPlayer(self:GetController().Player);
			PrimitiveMan:DrawTextPrimitive(screen, self.AboveHUDPos + Vector(0, -12), "Pick Up: ride the horse", true, 1);
		end
	end
end

return Ride;
