-- A catapult, worked by one warrior, that can also throw a second one.
-- Getting on and off, and the keys for it, are the warrior's side of it: Actors/Shared/Scripts/Moves/Crew.lua. What it throws is in Payload.lua.
local Launch = require("Actors/Emplacements/Catapult/Launch");

-- Where the arm turns, and where things happen around it, facing right
local PIVOT = Vector(20, -10);
local PASSENGER = Vector(10, -70);
local PAYLOAD_OFFSET = Vector(7, -72);

-- After a shot, somebody has to wind the arm back, lock it, and put something new in the spoon. In ms
local WIND_DELAY, WIND_DURATION = 1000, 2500;
local LOCK_DURATION = 600;
local LOAD_DELAY, LOAD_DURATION = 240, 700;
local FIRE_DELAY = 200;

local function sound(name)
	return CreateSoundContainer(name .. " Valiance Catapult", "Valiance.rte");
end

function Create(self)
	-- This is how warriors recognize it
	self:SetNumberValue("Valiance_Catapult", 1);
	self.PlayerControllable = false;
	self.HUDVisible = false;
	self.LimbPushForcesAndCollisionsDisabled = true;
	
	self.CatapultSounds = {
		Pre = sound("Pre"), Release = sound("Release"), EarlyLaunch = sound("EarlyLaunch"), Launch = sound("Launch"),
		Draw = sound("Draw"), DrawFull = sound("DrawFull"), Wind = sound("Wind"), Lock = sound("Lock"), Load = sound("Load"),
		ClusterSeparate = sound("ClusterSeparate")
	};
	
	-- "Ready", "Firing", "Releasing", "Winding", "Locking" or "Loading", and how long for, in ms.
	-- Time stands still while there's nobody to work it.
	self.CatapultState = "Ready";
	self.CatapultTime = 0;
	-- How far back the arm is, from 0 to 1
	self.CatapultDraw = Launch.BaseDraw;
	-- "Large Rock", "Rock Cluster", "Fire Barrel" or "Nothing"
	self.CatapultLoad = "Large Rock";
	
	self.CatapultWiggle = 0;
	self.CatapultWiggleDrag = 0;
	self.CatapultLastAngle = math.rad(90) * self.CatapultDraw;
end

function ThreadedUpdate(self)
	self:RequestSyncedUpdate();
end

local function setState(self, state)
	self.CatapultState = state;
	self.CatapultTime = 0;
end

-- role is "Gunner" or "Passenger"
local function getCrew(self, role)
	local key = "Valiance_Catapult" .. role;
	if not self:NumberValueExists(key) then
		return nil;
	end
	local warrior = MovableMan:FindObjectByUniqueID(self:GetNumberValue(key));
	if warrior and IsAHuman(warrior) and MovableMan:ValidMO(warrior) and warrior:GetNumberValue("Valiance_WorkingCatapult") == self.UniqueID then
		return ToAHuman(warrior);
	end
	self:RemoveNumberValue(key);
	return nil;
end

local function getArm(self)
	for part in self.Attachables do
		if part.PresetName == "Arm Valiance Catapult" then
			return part;
		end
	end
	return nil;
end

local function getPayload(arm)
	for part in arm.Attachables do
		if part:NumberValueExists("Valiance_Payload") then
			return part;
		end
	end
	return nil;
end

local function unload(arm)
	local payload = getPayload(arm);
	if payload then
		payload.ToDelete = true;
	end
end

local function load(self, arm)
	unload(arm);
	if self.CatapultLoad ~= "Nothing" then
		local payload = CreateAttachable(self.CatapultLoad .. " Valiance Catapult", "Valiance.rte");
		payload:SetNumberValue("Valiance_Payload", 1);
		payload.ParentOffset = PAYLOAD_OFFSET;
		arm:AddAttachable(payload);
	end
end

-- Same as with horses: it's on the side of whoever works it, and then goes back to whoever had it.
-- Those that stand around in levels should belong to nobody (Team = -1), so that anyone can take them.
local function takeSides(self, gunner)
	if gunner and not self.CatapultOwnTeam then
		self.CatapultOwnTeam = self.Team;
	end
	local team = gunner and gunner.Team or self.CatapultOwnTeam;
	if team and self.Team ~= team then
		MovableMan:ChangeActorTeam(self, team);
	end
	if not gunner then
		self.CatapultOwnTeam = nil;
	end
end

-- People can walk past it, or it would block the way. Weapons hit it either way.
local function letPeoplePass(mo)
	mo.IgnoresActorHits = true;
	for part in mo.Attachables do
		letPeoplePass(part);
	end
end

-- Stands back up after being pushed over
local function balance(self)
	if math.abs(self.RotAngle) > 0.6 and math.abs(self.AngularVel) < 7 then
		self.AngularVel = self.AngularVel - (self.RotAngle > 0 and 1 or -1);
	end
end

local function throwPayload(self, arm, draw)
	local payload = getPayload(arm);
	if not payload then
		return;
	end
	local vel = self.Vel + Launch.GetVelocity(draw, self.FlipFactor):RadRotate(self.RotAngle);
	local pos = Vector(payload.Pos.X, payload.Pos.Y);
	if self.CatapultLoad == "Rock Cluster" then
		payload.ToDelete = true;
		self.CatapultSounds.ClusterSeparate:Play(pos);
		for i = 1, 6 do
			local rocklet = CreateAttachable("Rocklet Valiance Catapult", "Valiance.rte");
			rocklet.Pos = pos;
			rocklet.Vel = vel + Vector(RangeRand(1, 6), 0):RadRotate(math.random() * math.pi * 2);
			rocklet.AngularVel = RangeRand(-3, 3);
			rocklet.Team = self.Team;
			rocklet.IgnoresTeamHits = true;
			rocklet:SetNumberValue("Valiance_Launched", 1);
			MovableMan:AddParticle(rocklet);
		end
		return;
	end
	payload:RemoveFromParent(true, false);
	payload.Vel = vel;
	payload.AngularVel = RangeRand(-6, 6);
	payload.Team = self.Team;
	payload.IgnoresTeamHits = true;
	payload:SetNumberValue("Valiance_Launched", 1);
end

local function launch(self, arm, passenger)
	local draw = self.CatapultReleaseDraw;
	if draw < 1 then
		self.CatapultSounds.Release:Stop();
		self.CatapultSounds.EarlyLaunch:Play(self.Pos);
	end
	self.CatapultSounds.Launch:Play(self.Pos);
	throwPayload(self, arm, draw);
	if passenger then
		passenger.Vel = self.Vel + Launch.GetPassengerVelocity(draw, self.FlipFactor):RadRotate(self.RotAngle);
		-- Crew.lua lets go of them when it sees this
		passenger:SetNumberValue("Valiance_Launched", 1);
	end
	-- Those are only loaded when somebody asks for them
	if self.CatapultLoad == "Fire Barrel" or self.CatapultLoad == "Nothing" then
		self.CatapultLoad = "Large Rock";
	end
end

local function stopDrawing(self)
	if self.CatapultDrawing then
		self.CatapultDrawing = false;
		self.CatapultSounds.Draw:FadeOut(100);
	end
end

local states = {};

function states.Ready(self, arm, gunner, passenger, fire, draw)
	if fire then
		setState(self, "Firing");
		self.CatapultSounds.Pre:Play(self.Pos);
	elseif draw and self.CatapultDraw < 1 then
		if not self.CatapultDrawing then
			self.CatapultDrawing = true;
			self.CatapultSounds.Draw:Play(self.Pos);
		end
		self.CatapultDraw = self.CatapultDraw + (self.CatapultDraw * 0.3 + 0.05) * TimerMan.DeltaTimeSecs;
		if self.CatapultDraw >= 1 then
			self.CatapultDraw = 1;
			self.CatapultSounds.DrawFull:Play(self.Pos);
		end
	end
end

function states.Firing(self)
	if self.CatapultTime >= FIRE_DELAY then
		setState(self, "Releasing");
		self.CatapultReleaseDraw = self.CatapultDraw;
		self.CatapultSounds.Release:Play(self.Pos);
	end
end

function states.Releasing(self, arm, gunner, passenger)
	local progress = self.CatapultTime / Launch.GetDuration(self.CatapultReleaseDraw);
	-- Most of it is the ropes getting going
	self.CatapultDraw = self.CatapultReleaseDraw * math.max(0, math.min(1, (1 - progress) * 4));
	if progress >= 1 then
		launch(self, arm, passenger);
		setState(self, "Winding");
	end
end

function states.Winding(self)
	if self.CatapultTime > WIND_DELAY then
		if not self.CatapultWindSoundPlayed then
			self.CatapultWindSoundPlayed = true;
			self.CatapultSounds.Wind:Play(self.Pos);
		end
		local progress = math.min((self.CatapultTime - WIND_DELAY) / WIND_DURATION, 1);
		self.CatapultDraw = Launch.BaseDraw * progress;
		if progress >= 1 then
			self.CatapultWindSoundPlayed = false;
			setState(self, "Locking");
			self.CatapultSounds.Lock:Play(self.Pos);
		end
	end
end

function states.Locking(self)
	if self.CatapultTime > LOCK_DURATION then
		setState(self, self.CatapultLoad == "Nothing" and "Ready" or "Loading");
		self.CatapultLoaded = false;
	end
end

function states.Loading(self, arm)
	if self.CatapultTime > LOAD_DELAY and not self.CatapultLoaded then
		self.CatapultLoaded = true;
		self.CatapultSounds.Load:Play(self.Pos);
		load(self, arm);
	end
	if self.CatapultTime > LOAD_DELAY + LOAD_DURATION then
		setState(self, "Ready");
	end
end

-- Somebody picked something else from the pie menu, or climbed into the spoon
local function changeLoad(self, arm, new)
	if new == self.CatapultLoad then
		return;
	end
	self.CatapultLoad = new;
	if self.CatapultState == "Ready" or self.CatapultState == "Loading" then
		unload(arm);
		if new == "Nothing" then
			self.CatapultSounds.Load:Play(self.Pos);
			setState(self, "Ready");
		else
			setState(self, "Loading");
			self.CatapultLoaded = false;
		end
	end
end

-- The arm shakes when it stops
local function moveArm(self, arm)
	local angle = math.rad(90) * self.CatapultDraw;
	local delta = TimerMan.DeltaTimeSecs;
	local change = math.max(-math.rad(30), math.min(math.rad(30), self.CatapultLastAngle - angle));
	self.CatapultLastAngle = angle;
	local wiggle = math.max(-math.rad(15), math.min(math.rad(15), self.CatapultWiggle - change * delta * 100));
	self.CatapultWiggleDrag = (self.CatapultWiggleDrag + wiggle * delta * 15) / (1 + delta * 15);
	self.CatapultWiggle = (wiggle - self.CatapultWiggleDrag * delta * 25) / (1 + delta * 0.5);
	arm.InheritedRotAngleOffset = angle + self.CatapultWiggle;
end

local function carry(self, gunner, passenger)
	if gunner then
		-- They walk to their place by themselves, see Crew.lua. Moving them from here would leave their feet behind and make them sink
		gunner.HFlipped = self.HFlipped;
	end
	if passenger and not passenger:NumberValueExists("Valiance_Launched") then
		local angle = math.rad(90) * self.CatapultDraw + self.CatapultWiggle;
		local seat = Vector(PIVOT.X * self.FlipFactor, PIVOT.Y):RadRotate(self.RotAngle)
			+ Vector(PASSENGER.X * self.FlipFactor, PASSENGER.Y):RadRotate(self.RotAngle + angle * self.FlipFactor);
		passenger.Pos = self.Pos + seat;
		passenger.Vel = Vector(self.Vel.X, self.Vel.Y);
		passenger.HFlipped = self.HFlipped;
		passenger.RotAngle = self.RotAngle + angle * self.FlipFactor * 0.5;
		passenger.AngularVel = 0;
	end
end

-- This runs right before the game puts all the attached parts in their places, so everything moved here ends up exactly where it should.
function SyncedUpdate(self)
	if self.Health <= 0 then
		self:GibThis();
		return;
	end
	local arm = getArm(self);
	if not arm then
		return;
	end
	if not self.CatapultSetUp then
		self.CatapultSetUp = true;
		letPeoplePass(self);
		load(self, arm);
	end
	
	local gunner, passenger = getCrew(self, "Gunner"), getCrew(self, "Passenger");
	takeSides(self, gunner);
	balance(self);
	
	-- While something's on its way out, what comes next has to wait
	local launching = self.CatapultState == "Firing" or self.CatapultState == "Releasing";
	local fire, draw = false, false;
	for _, warrior in ipairs({gunner or false, passenger or false}) do
		if warrior then
			fire = fire or warrior:NumberValueExists("Valiance_CatapultFire");
			draw = draw or warrior:NumberValueExists("Valiance_CatapultDraw");
			if warrior:StringValueExists("Valiance_CatapultLoad") and not launching then
				if not passenger then
					changeLoad(self, arm, warrior:GetStringValue("Valiance_CatapultLoad"));
				end
				warrior:RemoveStringValue("Valiance_CatapultLoad");
			end
		end
	end
	if passenger and not launching and not passenger:NumberValueExists("Valiance_Launched") then
		changeLoad(self, arm, "Nothing");
	end
	
	if not (gunner and draw and self.CatapultState == "Ready" and self.CatapultDraw < 1) then
		stopDrawing(self);
	end
	-- Once it's let go there's no stopping it
	if gunner or self.CatapultState == "Firing" or self.CatapultState == "Releasing" then
		self.CatapultTime = self.CatapultTime + TimerMan.DeltaTimeMS;
		states[self.CatapultState](self, arm, gunner, passenger, fire, draw);
	elseif self.CatapultState == "Winding" and self.CatapultWindSoundPlayed then
		self.CatapultSounds.Wind:Stop();
		self.CatapultWindSoundPlayed = false;
	end
	moveArm(self, arm);
	carry(self, gunner, passenger);
	
	-- For the warrior's side
	self:SetStringValue("Valiance_CatapultState", self.CatapultState);
	self:SetNumberValue("Valiance_CatapultDrawn", self.CatapultDraw);
end

function Destroy(self)
	self.CatapultSounds.Draw:Stop();
	self.CatapultSounds.Wind:Stop();
end
