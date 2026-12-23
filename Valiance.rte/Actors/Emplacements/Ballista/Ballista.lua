-- A ballista, worked by one warrior. It shoots one heavy bolt, and then takes its time to get ready for the next.
-- Getting on and off, and the keys for it, are the warrior's side of it: Actors/Shared/Scripts/Moves/Crew.lua and Crewing.lua.
local Engine = require("Actors/Emplacements/Engine");
local Aim = require("Actors/Emplacements/Ballista/Aim");

local FIRE_DELAY = 440;
-- After a shot, somebody has to pull the string back, lock it, and put in a new bolt. In ms
local PULL_DELAY, PULL_DURATION = 1000, 5360;
local LOCK_DELAY, LOCK_DURATION = 315, 1350;
local LOAD_DELAY, LOAD_DURATION = 240, 500;
-- How often the handle goes around for that
local HANDLE_TURNS = 5;
-- How fast it turns to where it's aimed, in radians per second
local TURN_SPEED = 2.5;
-- How far it jumps back with a shot, in pixels
local RECOIL = 4;

local function sound(name)
	return CreateSoundContainer(name .. " Valiance Ballista", "Valiance.rte");
end

function Create(self)
	Engine.Create(self, "Ballista");
	self.BallistaSounds = {Pre = sound("Pre"), Fire = sound("Fire"), Pull = sound("Pull"), LockPrepare = sound("LockPrepare"), Lock = sound("Lock"), LoadPrepare = sound("LoadPrepare"), Load = sound("Load")};
	
	-- "Ready", "Firing", "Pulling", "Locking" or "Loading", and how long for, in ms.
	-- Time stands still while there's nobody to work it.
	self.BallistaState = "Ready";
	self.BallistaTime = 0;
	self.BallistaAim = 0;
	self.BallistaRecoil = 0;
end

function ThreadedUpdate(self)
	self:RequestSyncedUpdate();
end

local function setState(self, state)
	self.BallistaState = state;
	self.BallistaTime = 0;
	self.BallistaSoundPlayed = false;
end

local function getPart(mo, name)
	for part in mo.Attachables do
		if part.PresetName == name .. " Valiance Ballista" then
			return part;
		end
	end
	return nil;
end

local function setLoaded(bow, loaded)
	local bolt = getPart(bow, "Loaded Bolt");
	if bolt then
		-- There's nothing to see on the second frame
		bolt.Frame = loaded and 0 or 1;
	end
end

-- Plays the sound of the state it's in, once, when it's time for that
local function playOnce(self, name)
	if not self.BallistaSoundPlayed then
		self.BallistaSoundPlayed = true;
		self.BallistaSounds[name]:Play(self.Pos);
	end
end

local function shoot(self, bow)
	self.BallistaSounds.Fire:Play(self.Pos);
	setLoaded(bow, false);
	self.BallistaRecoil = RECOIL;
	local bolt = CreateMOSRotating("Bolt Valiance Ballista", "Valiance.rte");
	bolt.Pos = Aim.GetMuzzle(self);
	bolt.HFlipped = self.HFlipped;
	bolt.RotAngle = self.RotAngle + self.BallistaAim * self.FlipFactor;
	bolt.Vel = Vector(self.Vel.X, self.Vel.Y);
	bolt.Team = self.Team;
	bolt.IgnoresTeamHits = true;
	MovableMan:AddParticle(bolt);
end

local states = {};

function states.Ready(self, bow, fire)
	if fire then
		setState(self, "Firing");
		self.BallistaSounds.Pre:Play(self.Pos);
	end
end

function states.Firing(self, bow)
	if self.BallistaTime >= FIRE_DELAY then
		shoot(self, bow);
		setState(self, "Pulling");
	end
end

function states.Pulling(self, bow)
	if self.BallistaTime > PULL_DELAY then
		playOnce(self, "Pull");
		self.BallistaPulled = math.min((self.BallistaTime - PULL_DELAY) / PULL_DURATION, 1);
		if self.BallistaPulled >= 1 then
			self.BallistaPulled = 0;
			setState(self, "Locking");
			self.BallistaSounds.LockPrepare:Play(self.Pos);
		end
	end
end

function states.Locking(self)
	if self.BallistaTime > LOCK_DELAY then
		playOnce(self, "Lock");
	end
	if self.BallistaTime > LOCK_DELAY + LOCK_DURATION then
		setState(self, "Loading");
		self.BallistaSounds.LoadPrepare:Play(self.Pos);
	end
end

function states.Loading(self, bow)
	if self.BallistaTime > LOAD_DELAY then
		playOnce(self, "Load");
		setLoaded(bow, true);
	end
	if self.BallistaTime > LOAD_DELAY + LOAD_DURATION then
		setState(self, "Ready");
	end
end

-- The string runs out again if whoever's pulling it lets go
local function letGo(self)
	if self.BallistaState == "Pulling" and self.BallistaTime > PULL_DELAY then
		self.BallistaSounds.Pull:Stop();
		self.BallistaPulled = 0;
		setState(self, "Pulling");
	end
end

local function turn(self, bow, gunner)
	local delta = TimerMan.DeltaTimeSecs;
	if gunner and gunner:NumberValueExists("Valiance_EngineAim") then
		local difference = math.max(-Aim.Range, math.min(Aim.Range, gunner:GetNumberValue("Valiance_EngineAim"))) - self.BallistaAim;
		self.BallistaAim = self.BallistaAim + math.max(-TURN_SPEED * delta, math.min(TURN_SPEED * delta, difference));
	end
	bow.InheritedRotAngleOffset = self.BallistaAim;
	
	self.BallistaRecoil = math.max(0, self.BallistaRecoil - RECOIL * delta * 4);
	bow.JointOffset = Vector(Aim.BowJoint.X + self.BallistaRecoil, Aim.BowJoint.Y);
	
	local handle = getPart(bow, "Handle");
	if handle then
		handle.InheritedRotAngleOffset = -math.pi * 2 * HANDLE_TURNS * (self.BallistaPulled or 0);
	end
end

-- This runs right before the game puts all the attached parts in their places, so everything moved here ends up exactly where it should.
function SyncedUpdate(self)
	if self.Health <= 0 then
		self:GibThis();
		return;
	end
	local bow = getPart(self, "Bow");
	if not bow then
		return;
	end
	if not self.BallistaSetUp then
		self.BallistaSetUp = true;
		Engine.LetPeoplePass(self);
	end
	
	local gunner = Engine.GetCrew(self, "Gunner");
	Engine.TakeSides(self, gunner);
	Engine.Balance(self);
	turn(self, bow, gunner);
	
	-- Once it's let go there's no stopping it
	if gunner or self.BallistaState == "Firing" then
		self.BallistaTime = self.BallistaTime + TimerMan.DeltaTimeMS;
		states[self.BallistaState](self, bow, gunner and gunner:NumberValueExists("Valiance_EngineFire"));
	else
		letGo(self);
	end
	if gunner then
		-- They walk to their place by themselves, see Crew.lua
		gunner.HFlipped = self.HFlipped;
	end
	
	-- For the warrior's side
	self:SetStringValue("Valiance_EngineState", self.BallistaState);
	self:SetNumberValue("Valiance_EngineAim", self.BallistaAim);
end

function Destroy(self)
	self.BallistaSounds.Pull:Stop();
end
