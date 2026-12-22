-- Throwing a melee weapon: the auxiliary actor hotkey (O, or left on the d-pad). It's wound up first, which can be cancelled by blocking,
-- and then flies where its owner is aiming. Blades and points fly straight, everything else spins, and only what's sharp sticks.
-- The movement, timing, speed and damage are from the original Mordhau mod.
-- Needs to be listed between the weapon's MordhauStats.lua and MordhauSystem.lua in the .ini.
local Flight = require("Devices/Weapons/Shared/ValianceFlight");

local NAME = "Throw PhaseSet";
-- In m/s, on top of the thrower's own speed
local THROW_SPEED = 35;

-- The two ways of throwing. windup, hold and throw are in ms, wounds are what a hit deals, and depth is how far from its middle
-- the part that sticks in is, from 0 to 1.

-- Over the shoulder like a spear
local function straight(windup, hold, throw, wounds, pitch, depth)
	return {
		steps = {
			{time = windup, angle = -90, offset = {-15, -15}},
			{time = hold, angle = -90, offset = {-15, -15}},
			{time = throw, angle = -90, offset = {6, -15}},
		},
		wounds = wounds, pitch = pitch, depth = depth, sound = "Javelin",
	};
end

-- From behind the head, letting it spin. No depth means that it's blunt.
local function spinning(windup, hold, throw, wounds, pitch, back, release, depth)
	return {
		steps = {
			{time = windup, angle = back.angle, offset = back.offset},
			{time = hold, angle = back.angle, offset = back.offset},
			{time = throw, angle = back.release or -90, offset = release},
		},
		wounds = wounds, pitch = pitch, depth = depth, sound = "ThrowingAxe", spins = true,
	};
end

local SHORT = {angle = 100, offset = {-5, -15}};
local LONG = {angle = 120, offset = {-15, -15}};
-- Muskets are held by the wrong end, and swing less far
local CLUB = {angle = 20, offset = {-15, -15}, release = -150};
local LOW, HIGH = {6, -2}, {6, -15};

local THROWS = {
	["Greatsword"] = straight(800, 500, 100, 10, 0.9, 0.6),
	["Halberd"] = straight(800, 500, 100, 10, 0.9, 0.7),
	["Longsword"] = straight(700, 500, 100, 8, 1, 0.6),
	["Peasant Fork"] = straight(700, 500, 100, 3, 1, 0.7),
	
	["Axe"] = spinning(300, 250, 100, 7, 1, SHORT, LOW, 0.35),
	["Greataxe"] = spinning(1200, 400, 250, 20, 0.7, LONG, HIGH, 0.5),
	["Shortsword"] = spinning(300, 100, 100, 4, 1.4, SHORT, LOW, 0.5),
	
	["Flail"] = spinning(250, 250, 100, 5, 1, LONG, LOW),
	["Maul"] = spinning(1200, 400, 250, 15, 0.7, LONG, HIGH),
	["Peasant Club"] = spinning(1200, 400, 250, 5, 0.8, LONG, HIGH),
	["Peasant Pan"] = spinning(250, 250, 100, 4, 1, LONG, LOW),
	["Peasant Shovel"] = spinning(700, 400, 250, 5, 0.95, LONG, HIGH),
	["Warhammer"] = spinning(250, 250, 100, 5, 1, LONG, LOW),
	
	["Charleville Club"] = spinning(400, 400, 140, 6, 0.92, CLUB, HIGH),
	["Sawn-off Charleville Club"] = spinning(200, 200, 140, 2, 1.1, CLUB, HIGH),
};

-- The usual swing, to copy everything from that a throw doesn't change
local function findUsualSwing(self)
	for _, phaseSet in ipairs(self.PhaseSets) do
		if phaseSet.Name == self.PrimaryInputPhaseSetName then
			return phaseSet;
		end
	end
end

local function addPhaseSet(self, throw, usual)
	local phaseSet = {};
	for key, value in pairs(usual) do
		phaseSet[key] = value;
	end
	phaseSet.Name = NAME;
	phaseSet.sameInputComboPhaseSet = nil;
	phaseSet.Phases = {};
	
	local angle, offset = self.IdleRotation, {0, 0};
	for i, step in ipairs(throw.steps) do
		local phase = {};
		for key, value in pairs(usual.Phases[1]) do
			phase[key] = value;
		end
		phase.Name = "Throw " .. i;
		phase.Duration = step.time;
		phase.canBeBlockCancelled = i < #throw.steps;
		phase.allowsPhaseSetBuffering = false;
		phase.canComboOut = false;
		phase.canBeBlocked = false;
		phase.doesDamage = false;
		phase.soundStart = nil;
		phase.soundEnd = nil;
		
		phase.angleStart = angle;
		phase.angleEnd = step.angle;
		phase.angleEasingFunc = self.EaseLinear;
		phase.stanceOffsetStart = Vector(offset[1], offset[2]);
		phase.stanceOffsetEnd = Vector(step.offset[1], step.offset[2]);
		phase.stanceEasingFunc = self.EaseLinear;
		phase.frameStart = self.IdleFrame;
		phase.frameEnd = self.IdleFrame;
		phase.frameEasingFunc = self.EaseLinear;
		phase.enterPhaseCallback = function (self) end
		phase.constantCallback = function (self) end
		phase.exitPhaseCallback = function (self) end
		if i == #throw.steps then
			phase.exitPhaseCallback = function (self)
				-- Letting go has to wait until everything has been updated
				self.ThrowRequested = true;
				self:RequestSyncedUpdate();
			end
		end
		phaseSet.Phases[i] = phase;
		angle, offset = step.angle, step.offset;
	end
	table.insert(self.PhaseSets, phaseSet);
end

function Create(self)
	local throw = THROWS[self.PresetName];
	local usual = findUsualSwing(self);
	if not throw or not usual then
		return;
	end
	addPhaseSet(self, throw, usual);
	self.CanBeThrown = true;
	Flight.Create(self);
	
	-- Everything ValianceFlight needs to know
	self.ThrowWounds = throw.wounds;
	self.WoundMultiplier = 1;
	self.Blunt = not throw.depth;
	self.Dismembers = not self.Blunt;
	self.MinStickSpeed = 13;
	self.StickDepth = throw.depth or 0;
	self.StickTime = RangeRand(4000, 8000);
	self.PointsUp = true;
	self.StickAngle = throw.spins and math.rad(60) or 0;
	
	self.ThrowSound = CreateSoundContainer("Throw Valiance " .. throw.sound, "Valiance.rte");
	self.ThrowSound.Pitch = throw.pitch;
	if throw.spins then
		self.SpinSpeed = 0.6;
		self.SpinSound = CreateSoundContainer("Spin Valiance ThrowingAxe", "Valiance.rte");
		self.SpinSound.Pitch = throw.pitch * 1.5;
		self.SpinSoundTime = 300;
	end
	self.FleshSound = not throw.spins and self.HitSFX.StabFlesh or self.HitSFX.SlashFlesh or self.HitSFX.Default;
	self.MetalSound = not throw.spins and self.HitSFX.StabMetal or self.HitSFX.SlashMetal or self.HitSFX.Default;
	self.TerrainSounds = {};
	for _, name in ipairs({"Concrete", "Dirt", "Sand", "SolidMetal"}) do
		self.TerrainSounds[name] = CreateSoundContainer("Thrown Hit " .. name .. " Valiance", "Valiance.rte");
	end
end

function OnAttach(self, newParent)
	if self.CanBeThrown then
		Flight.PickUp(self);
		self.ThrowRequested = false;
		self.ThrowTouchedGround = false;
	end
end

function OnDetach(self)
	if self.CanBeThrown then
		self.State = self.ThrowVel and "Thrown" or "Loose";
		self.StateTimer:Reset();
	end
end

local function startThrow(self)
	if self.PlayingPhaseSet then
		-- MordhauSystem does it when the attack that's going on allows it
		self:SetStringValue("Mordhau_AIAttackPhaseSetInput", NAME);
	elseif self.FlinchCooldownTimer:IsPastSimMS(self.FlinchCooldown) and self.ParriedCooldownTimer:IsPastSimMS(self.ParryCooldown) then
		-- Same as MordhauSystem's playPhaseSet, which we can't reach from here
		self.CurrentPhaseSet = self.PhaseSetIndexForName[NAME];
		self.CurrentPhase = 1;
		self.CurrentPhaseData = nil;
		self.CurrentPhaseSetInput = NAME;
		self.PlayingPhaseSet = true;
		self.PhaseTimer:Reset();
		self.MessageReturn_BlockResponse = nil;
		self.PhaseSetWasBlocked = false;
		self.PhaseSetWasParried = false;
		self.PhaseSetWasInterruptedByTerrain = false;
		self.HFlipSwitches = 0;
		self.HitMOTable = {};
		self:SetNumberValue("Mordhau_AIWeaponCurrentlyAttacking", 1);
		self:SetNumberValue("Mordhau_AIWeaponCurrentRange", self.PhaseSets[self.CurrentPhaseSet].AIRange);
		self:RemoveNumberValue("Mordhau_AIBlockedAnAttack");
		self:RemoveNumberValue("Mordhau_AIParriedAnAttack");
		self:RequestSyncedUpdate();
		self.SyncedMessageActorAboutPhaseSet = true;
	end
end

function ThreadedUpdate(self)
	-- Set by whoever holds it, see Moves/Throw.lua
	if self:NumberValueExists("Valiance_ThrowInput") then
		self:RemoveNumberValue("Valiance_ThrowInput");
		if self.CanBeThrown and self.Parent and MovableMan:ValidMO(self.Parent) then
			startThrow(self);
		end
	end
end

function SyncedUpdate(self)
	if not self.ThrowRequested then
		return;
	end
	self.ThrowRequested = false;
	local root = self:GetRootParent();
	if not IsAHuman(root) or ToAHuman(root).Health <= 0 then
		return;
	end
	local thrower = ToAHuman(root);
	local team = thrower.Team;
	local direction = Vector(1, 0):RadRotate(thrower:GetAimAngle(true));
	self.ThrowVel = thrower.Vel + direction * THROW_SPEED;
	
	-- Long weapons are held far from the line their owner aims along, and would fly over whoever is in front. The middle of the weapon
	-- can also be past them already, so ValianceFlight looks all the way from the shoulder.
	local arm = thrower.FGArm or thrower.BGArm;
	self.ThrownFrom = arm and Vector(arm.JointPos.X, arm.JointPos.Y) or Vector(thrower.Pos.X, thrower.Pos.Y);
	local reach = SceneMan:ShortestDistance(self.ThrownFrom, self.Pos, SceneMan.SceneWrapsX);
	local distance = math.max(reach.X * direction.X + reach.Y * direction.Y, 10);
	
	self:RemoveFromParent(true, true);
	self.Pos = self.ThrownFrom + direction * distance;
	self.Vel = self.ThrowVel;
	self.ThrowVel = nil;
	-- So that it doesn't hit friends on the way. ValianceFlight makes it nobody's again.
	self.Team = team;
	self.IgnoresTeamHits = true;
	-- The other end of a long one would scrape the ground while spinning, and stop it right away. ValianceFlight turns this off again,
	-- and looks out for the ground and walls until then.
	self.IgnoreTerrain = true;
end

function Update(self)
	if self.CanBeThrown and self.State ~= "Held" then
		if self.ThrowTouchedGround then
			self.ThrowTouchedGround = false;
			Flight.TouchGround(self);
		end
		Flight.Update(self);
	end
end

function OnCollideWithTerrain(self, terrainID)
	self.ThrowTouchedGround = self.State == "Thrown";
end
