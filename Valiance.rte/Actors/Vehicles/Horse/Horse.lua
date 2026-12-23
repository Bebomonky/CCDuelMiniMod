-- A horse that carries one warrior. The body and legs are in Body.lua, everything it says is in Voice.lua,
-- and getting on and off is done by the warrior, in Actors/Shared/Scripts/Moves/Ride.lua.
local Body = require("Actors/Vehicles/Horse/Body");
local Voice = require("Actors/Vehicles/Horse/Voice");

function Create(self)
	-- This is how warriors recognize something they can ride
	self:SetNumberValue("Valiance_Horse", 1);
	-- It goes nowhere without a rider
	self.PlayerControllable = false;
	-- Otherwise it says that it has no turret
	self.HUDVisible = false;
	-- The body doesn't use the game's own legs
	self.LimbPushForcesAndCollisionsDisabled = true;
	
	self.HorseMountDuration = 1000;
	
	Body.Create(self);
	Voice.Create(self);
end

function ThreadedUpdate(self)
	self:RequestSyncedUpdate();
end

local function getRider(self)
	if not self:NumberValueExists("Valiance_HorseRider") then
		return nil;
	end
	local rider = MovableMan:FindObjectByUniqueID(self:GetNumberValue("Valiance_HorseRider"));
	if rider and IsAHuman(rider) and MovableMan:ValidMO(rider) and rider:GetNumberValue("Valiance_RidingHorse") == self.UniqueID then
		return ToAHuman(rider);
	end
	self:RemoveNumberValue("Valiance_HorseRider");
	return nil;
end

-- Whoever was added to the game first is drawn over the others. The rider has to be in front of the horse
local function getBehind(self, rider)
	for actor in MovableMan.Actors do
		if actor.UniqueID == rider.UniqueID then
			return;
		elseif actor.UniqueID == self.UniqueID then
			break;
		end
	end
	MovableMan:AddActor(MovableMan:RemoveActor(self));
end

-- It's on the rider's side for as long as they're riding, so that their own weapons don't hit it, and then goes back to whoever had it.
-- Those that stand around in levels should belong to nobody (Team = -1), so that anyone can take them.
local function takeSides(self, rider)
	if rider and not self.HorseOwnTeam then
		self.HorseOwnTeam = self.Team;
	end
	local team = rider and rider.Team or self.HorseOwnTeam;
	if team and self.Team ~= team then
		MovableMan:ChangeActorTeam(self, team);
	end
	if not rider then
		self.HorseOwnTeam = nil;
	end
end

local function isSomeoneInside(self, rider)
	for actor in MovableMan.Actors do
		if actor.UniqueID ~= self.UniqueID and actor.UniqueID ~= rider.UniqueID and actor.Team ~= self.Team then
			local offset = SceneMan:ShortestDistance(self.Pos, actor.Pos, SceneMan.SceneWrapsX);
			if math.abs(offset.X) < 45 and math.abs(offset.Y) < 45 then
				return true;
			end
		end
	end
	return false;
end

local function setSolid(self, mo, solid)
	mo.IgnoresActorHits = not solid;
	for part in mo.Attachables do
		setSolid(self, part, solid);
	end
end

-- People can walk past a horse that nobody's riding, or it would block the way. Weapons hit it either way.
-- With a rider it runs into people again, but not before everyone who was walking past is out of it, because that would crush them.
local function updateSolid(self, rider)
	local solid = rider ~= nil and (self.HorseSolid or not isSomeoneInside(self, rider));
	if solid ~= self.HorseSolid then
		self.HorseSolid = solid;
		setSolid(self, self, solid);
	end
end

-- Puts the rider in the saddle, or a bit closer to it if they're still getting on
local function carry(self, rider)
	if self.HorseRiderID ~= rider.UniqueID then
		self.HorseRiderID = rider.UniqueID;
		self.HorseMountTimer = Timer();
		self.HorseMountOffset = SceneMan:ShortestDistance(self.Pos, rider.Pos, SceneMan.SceneWrapsX);
		self.HorseMounting = true;
		self.HorseMountingSound:Play(self.Pos);
		getBehind(self, rider);
	end
	
	local seat = Vector(0, -10):RadRotate(self.RotAngle);
	if self.HorseMounting then
		local progress = math.min(self.HorseMountTimer.ElapsedSimTimeMS / self.HorseMountDuration, 1);
		-- Up and over, instead of through the horse
		seat = seat + (self.HorseMountOffset - seat) * (1 - progress) + Vector(0, -8 * math.sin(progress * math.pi));
		if progress >= 1 then
			self.HorseMounting = false;
			self.HorseMountGrabSound:Play(self.Pos);
		end
	end
	
	-- No sitting backwards
	rider.HFlipped = self.HFlipped;
	
	rider.Pos = self.Pos + seat;
	rider.Vel = Vector(self.HorseVel.X, self.HorseVel.Y);
	rider.RotAngle = self.HorseSlope * 0.5;
	rider.AngularVel = 0;
end

-- This runs right before the game puts all the attached parts in their places, so everything moved here ends up exactly where it should.
function SyncedUpdate(self)
	local direction, jump = 0, false;
	local rider = self.Health > 0 and getRider(self) or nil;
	if rider then
		direction = rider:GetNumberValue("Valiance_RideDirection");
		jump = rider:NumberValueExists("Valiance_RideJump") and not self.HorseMounting;
	else
		self.HorseRiderID = nil;
		self.HorseMounting = false;
	end
	
	takeSides(self, rider);
	updateSolid(self, rider);
	
	if direction ~= 0 and self.Health > 0 then
		self.HFlipped = direction < 0;
	end
	Body.Update(self, direction, jump);
	if rider then
		carry(self, rider);
	end
	
	Voice.Update(self, rider);
end

function OnCollideWithTerrain(self, terrainID)
	Body.OnCollideWithTerrain(self);
end

function Destroy(self)
	Body.Destroy(self);
	Voice.Destroy(self);
end
