-- Lets our own weapon scripts add movements to a weapon, on top of the attacks in its MordhauStats.lua, and start them.
-- For scripts listed between the weapon's MordhauStats.lua and MordhauSystem.lua in the .ini.
local ExtraPhaseSets = {};

local function nothing(self) end

function ExtraPhaseSets.Find(self, name)
	for _, phaseSet in ipairs(self.PhaseSets) do
		if phaseSet.Name == name then
			return phaseSet;
		end
	end
end

local function findDamagingPhase(phaseSet)
	for _, phase in ipairs(phaseSet.Phases) do
		if phase.doesDamage then
			return phase;
		end
	end
end

local function copy(from)
	local to = {};
	for key, value in pairs(from) do
		to[key] = value;
	end
	return to;
end

-- Every step moves on from where the last one ended. It has a time in ms, and can have:
--   angle, offset, frame: where it ends. Without an angle or a frame it goes back to how the weapon is usually held.
--   sound: played when it starts.
--   cancellable: whether blocking stops it.
--   interruptible: whether an attack can start in the middle of it.
--   swing: the name of an attack, to hurt people just like that one does.
--   onEnd: called when it's over. There's nothing for the start, because MordhauSystem only ever calls that once per weapon.
-- Everything else is the same as in the weapon's usual swing. Returns nothing if it doesn't have one.
function ExtraPhaseSets.Add(self, name, steps)
	local usual = ExtraPhaseSets.Find(self, self.PrimaryInputPhaseSetName);
	if not usual then
		return;
	end
	local phaseSet = copy(usual);
	phaseSet.Name = name;
	phaseSet.sameInputComboPhaseSet = nil;
	phaseSet.Phases = {};
	
	local angle, offset, frame = self.IdleRotation, {0, 0}, self.IdleFrame;
	for i, step in ipairs(steps) do
		local swing = step.swing and ExtraPhaseSets.Find(self, step.swing);
		local damaging = swing and findDamagingPhase(swing);
		local phase = copy(damaging or usual.Phases[1]);
		phase.Name = name .. " " .. i;
		phase.Duration = step.time;
		phase.canBeBlockCancelled = step.cancellable or false;
		phase.allowsPhaseSetBuffering = step.interruptible or false;
		phase.canComboOut = step.interruptible or false;
		if not damaging then
			phase.canBeBlocked = false;
			phase.doesDamage = false;
		end
		phase.soundStart = step.sound;
		phase.soundEnd = nil;
		
		local angleEnd, frameEnd = step.angle or self.IdleRotation, step.frame or self.IdleFrame;
		local offsetEnd = step.offset or {0, 0};
		phase.angleStart = angle;
		phase.angleEnd = angleEnd;
		phase.angleEasingFunc = self.EaseLinear;
		phase.stanceOffsetStart = Vector(offset[1], offset[2]);
		phase.stanceOffsetEnd = Vector(offsetEnd[1], offsetEnd[2]);
		phase.stanceEasingFunc = self.EaseLinear;
		phase.frameStart = frame;
		phase.frameEnd = frameEnd;
		phase.frameEasingFunc = self.EaseLinear;
		phase.enterPhaseCallback = nothing;
		phase.constantCallback = nothing;
		phase.exitPhaseCallback = step.onEnd or nothing;
		phaseSet.Phases[i] = phase;
		angle, offset, frame = angleEnd, offsetEnd, frameEnd;
	end
	table.insert(self.PhaseSets, phaseSet);
	return phaseSet;
end

-- What the weapon is doing right now, or nil
function ExtraPhaseSets.GetCurrent(self)
	return self.PlayingPhaseSet and self.PhaseSets[self.CurrentPhaseSet] or nil;
end

function ExtraPhaseSets.Start(self, name)
	if self.PlayingPhaseSet then
		-- MordhauSystem does it when the attack that's going on allows it
		self:SetStringValue("Mordhau_AIAttackPhaseSetInput", name);
	elseif self.FlinchCooldownTimer:IsPastSimMS(self.FlinchCooldown) and self.ParriedCooldownTimer:IsPastSimMS(self.ParryCooldown) then
		-- Same as MordhauSystem's playPhaseSet, which we can't reach from here
		self.CurrentPhaseSet = self.PhaseSetIndexForName[name];
		self.CurrentPhase = 1;
		self.CurrentPhaseData = nil;
		self.CurrentPhaseSetInput = name;
		self.PlayingPhaseSet = true;
		self.PhaseTimer:Reset();
		self.MessageReturn_BlockResponse = nil;
		self.PhaseSetWasBlocked = false;
		self.PhaseSetWasParried = false;
		self.PhaseSetWasInterruptedByTerrain = false;
		self.HFlipSwitches = 0;
		self.HitMOTable = {};
		if self.PhaseSets[self.CurrentPhaseSet].isAttackingPhaseSet then
			self:SetNumberValue("Mordhau_AIWeaponCurrentlyAttacking", 1);
			self:SetNumberValue("Mordhau_AIWeaponCurrentRange", self.PhaseSets[self.CurrentPhaseSet].AIRange);
		else
			self:RemoveNumberValue("Mordhau_AIWeaponCurrentlyAttacking");
		end
		self:RemoveNumberValue("Mordhau_AIBlockedAnAttack");
		self:RemoveNumberValue("Mordhau_AIParriedAnAttack");
		self:RequestSyncedUpdate();
		self.SyncedMessageActorAboutPhaseSet = true;
	end
end

return ExtraPhaseSets;
