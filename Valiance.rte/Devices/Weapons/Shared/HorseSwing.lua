-- Swinging from the saddle: the usual swing goes over the heads of people on foot, so while riding it's replaced by a long sweep
-- down along the side of the horse. The movement and timing are from the original Mordhau mod.
-- Damage, reach and sounds are the ones of the weapon's own swing, so there's nothing about them here.
-- Needs to be listed between the weapon's MordhauStats.lua and MordhauSystem.lua in the .ini.

local NAME = "Horse Swing PhaseSet";

-- Each step moves on from where the last one ended.
-- time in MS, angle in degrees, offset of the hands in pixels, frame of the sprite. hits and blockable are what they say.
local function sweep(raise, back, hold, start, strike, turn, recover)
	return {
		{time = raise, angle = -180, offset = {-6, 0}, frame = 5},
		{time = back, angle = -300, offset = {-15, -5}, frame = 3},
		{time = hold, angle = -295, offset = {-15, -6}, frame = 3},
		{time = start, angle = -220, offset = {-7, 2}, frame = 0, blockable = true, sound = true},
		{time = start * 0.3, angle = -200, offset = {0, 3}, frame = 0, blockable = true},
		{time = strike, angle = -45, offset = {15, 7}, frame = 0, blockable = true, hits = true},
		-- The blade turns around
		{time = turn, angle = -40, offset = {12, 3}, fromFrame = 11, frame = 10, over = true},
		{time = turn, angle = -43, offset = {10, 0}, fromFrame = 10, frame = 11, over = true},
		{time = recover, offset = {0, 0}, fromFrame = 0, frame = 0, over = true},
	};
end

local SWINGS = {
	["Axe"] = sweep(170, 250, 300, 110, 110, 50, 250),
	["Flail"] = sweep(190, 300, 300, 110, 135, 50, 330),
	["Greatsword"] = sweep(250, 330, 330, 140, 210, 70, 1050),
	["Halberd"] = sweep(300, 200, 200, 180, 240, 70, 850),
	["Longsword"] = sweep(200, 350, 350, 110, 160, 50, 475),
	["Maul"] = sweep(300, 400, 400, 180, 300, 70, 1150),
	["Peasant Club"] = sweep(200, 350, 350, 110, 160, 50, 475),
	["Peasant Fork"] = sweep(200, 350, 350, 110, 160, 50, 475),
	["Peasant Pan"] = sweep(190, 300, 300, 110, 135, 50, 330),
	["Peasant Shovel"] = sweep(200, 350, 350, 110, 160, 50, 475),
	["Shortsword"] = sweep(150, 200, 300, 110, 110, 50, 250),
	["Warhammer"] = sweep(190, 300, 300, 110, 135, 50, 330),
	-- Over the head and all the way around, then back again
	["Greataxe"] = {
		{time = 330, angle = 25, offset = {2, -6}, frame = 2},
		{time = 330, angle = 15, offset = {6, -8}, frame = 0},
		{time = 350, angle = -240, offset = {-15, 11}, frame = 0, rayAngle = 55, blockable = true, hits = true, sound = true},
		{time = 350, angle = -280, offset = {-16, 15}, frame = 0},
		{time = 70, angle = -240, offset = {-12, 14}, frame = 0, rayAngle = 125, blockable = true, sound = true},
		{time = 259, angle = -90, offset = {0, 12}, frame = 0, rayAngle = 125, blockable = true, hits = true},
		{time = 100, angle = -45, offset = {15, 0}, frame = 0, over = true},
		{time = 350, angle = 40, offset = {13, -7}, frame = 0, over = true},
		{time = 250, offset = {0, 0}, frame = 0, over = true},
	},
};

-- The attack and the sound of the weapon's usual swing
local function findUsualSwing(self)
	for _, phaseSet in ipairs(self.PhaseSets) do
		if phaseSet.Name == self.PrimaryInputPhaseSetName then
			local attack, sound;
			for _, phase in ipairs(phaseSet.Phases) do
				attack = attack or (phase.doesDamage and phase) or nil;
				sound = (not attack or phase == attack) and phase.soundStart or sound;
			end
			return phaseSet, attack, sound;
		end
	end
end

function Create(self)
	local swing = SWINGS[self.PresetName];
	local usual, attack, sound = findUsualSwing(self);
	if not swing or not attack then
		return;
	end
	
	local phaseSet = {};
	for key, value in pairs(usual) do
		phaseSet[key] = value;
	end
	phaseSet.Name = NAME;
	phaseSet.sameInputComboPhaseSet = nil;
	phaseSet.Phases = {};
	
	local angle, offset, frame = self.IdleRotation, {0, 0}, self.IdleFrame;
	for i, step in ipairs(swing) do
		local phase = {};
		for key, value in pairs(attack) do
			phase[key] = value;
		end
		phase.Name = "Horse Swing " .. i;
		phase.Duration = step.time;
		phase.canBeBlockCancelled = i <= 3 or step.over or false;
		phase.allowsPhaseSetBuffering = step.hits or step.over or false;
		phase.canComboOut = step.over or false;
		phase.isAfterFinalAttackPhase = step.over or false;
		phase.canBeBlocked = step.blockable or false;
		phase.doesDamage = step.hits or false;
		phase.rayAngle = step.rayAngle or 110;
		-- Long weapons touch the ground on their way past the horse
		phase.isInterruptableByTerrain = false;
		phase.soundStart = step.sound and sound or nil;
		phase.soundEnd = nil;
		
		phase.angleStart = angle;
		phase.angleEnd = step.angle or self.IdleRotation;
		phase.angleEasingFunc = self.EaseLinear;
		phase.stanceOffsetStart = Vector(offset[1], offset[2]);
		phase.stanceOffsetEnd = Vector(step.offset[1], step.offset[2]);
		phase.stanceEasingFunc = self.EaseLinear;
		phase.frameStart = step.fromFrame or frame;
		phase.frameEnd = step.frame;
		phase.frameEasingFunc = self.EaseLinear;
		phaseSet.Phases[i] = phase;
		
		angle, offset, frame = phase.angleEnd, step.offset, step.frame;
	end
	table.insert(self.PhaseSets, phaseSet);
	
	-- How long it takes to hit, for the computer
	local time = 0;
	for _, step in ipairs(swing) do
		if step.hits then
			time = time + step.time * 0.5;
			break;
		end
		time = time + step.time;
	end
	self:SetNumberValue("Valiance_HorseSwingTime", time);
	self.HorseSwingUsualName = self.PrimaryInputPhaseSetName;
end

function ThreadedUpdate(self)
	if self.HorseSwingUsualName then
		local riding = self.Parent and MovableMan:ValidMO(self.Parent) and self.Parent:NumberValueExists("Valiance_RidingHorse");
		self.PrimaryInputPhaseSetName = riding and NAME or self.HorseSwingUsualName;
	end
end
