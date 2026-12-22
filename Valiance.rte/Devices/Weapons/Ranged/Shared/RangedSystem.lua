-- Shared by the crossbows and the flintlocks: step by step loading, delayed firing and recoil.
-- The weapon's own Stats script runs before this one and sets all the values used here.

-- Loading is a list of LoadSteps, done in order. If loading is interrupted, it carries on from the same step later.
--	prepare		time in ms before the step's sound plays
--	after		time in ms after it
--	sound		SoundContainer
--	rotation	how far to tilt the weapon, in degrees
--	rotationSpeed, stance	stay the same as in the step before if left out
--	halfway		whether to only start tilting halfway through prepare
--	frames		{from, to}, sprite frames to play during after
--	bump		how much to shake the weapon when the sound plays
--	resume		step to go back to if interrupted here

function Create(self)
	self.LoadStep = self:NumberValueExists("Valiance_LoadStep") and self:GetNumberValue("Valiance_LoadStep") or 1;
	if self:NumberValueExists("Valiance_Unloaded") then
		self:RemoveNumberValue("Valiance_Unloaded");
		if self.Magazine then
			self.Magazine.RoundCount = 0;
		end
	end
	self.LoadTimer = Timer();
	self.LoadSoundPlayed = false;
	self.WasLoading = false;
	
	self.FireDelayTimer = Timer();
	self.FirePending = false;
	self.TriggerHeld = false;
	
	self.IdleStanceOffset = Vector(math.abs(self.StanceOffset.X), self.StanceOffset.Y);
	self.IdleSharpStanceOffset = Vector(math.abs(self.SharpStanceOffset.X), self.SharpStanceOffset.Y);
	self.LoadStance = nil;
	self.IdleSharpLength = self.SharpLength;
	
	self.Rotation = 0;
	self.RotationSpeed = 9;
	self.LastRotAngle = self.RotAngle;
	self.LastHFlipped = self.HFlipped;
	self.VerticalAnim = 0;
	self.RecoilPhase = 0;
	self.RecoilStr = 0;
end

-- Also kept as a number value, so that FlintlockSwitch can read it
local function setLoadStep(self, step)
	self.LoadStep = step;
	self:SetNumberValue("Valiance_LoadStep", step);
end

function OnAttach(self, newParent)
	-- Time spent in the inventory or on the ground doesn't count towards loading
	self.LoadTimer:Reset();
	self.LoadSoundPlayed = false;
	self.FirePending = false;
	self.WasLoading = false;
	self.EquipSound:Play(self.Pos);
end

function OnDetach(self)
	self.FirePending = false;
	if self.LoadSteps[self.LoadStep] then
		self.LoadSteps[self.LoadStep].sound:Stop();
	end
	-- Never let the engine finish loading for us
	if self:IsReloading() then
		self.BaseReloadTime = 1000000;
	end
	self.InheritedRotAngleOffset = 0;
end

local function kick(self, strength)
	self.RecoilStr = self.RecoilStr + RangeRand(1, 2) * 0.5 * strength;
end

local function updateLoading(self)
	if not self.WasLoading then
		self.WasLoading = true;
		self.LoadTimer:Reset();
		self.LoadSoundPlayed = false;
		-- Give the engine the time left, so that the reload bar and the AI know how long it takes
		local left = 500;
		for i = self.LoadStep, #self.LoadSteps do
			left = left + self.LoadSteps[i].prepare + self.LoadSteps[i].after;
		end
		self.BaseReloadTime = left;
		self:GetReloadTimer():Reset();
	end
	
	local step = self.LoadSteps[self.LoadStep];
	local elapsed = self.LoadTimer.ElapsedSimTimeMS;
	self.RotationSpeed = step.rotationSpeed or self.RotationSpeed;
	local target = 0;
	if not step.halfway or elapsed > step.prepare / 2 then
		target = step.rotation;
		self.LoadStance = step.stance or self.LoadStance;
	end
	
	if elapsed > step.prepare then
		if not self.LoadSoundPlayed then
			self.LoadSoundPlayed = true;
			step.sound:Play(self.Pos);
			self.VerticalAnim = self.VerticalAnim + (step.bump or 0);
		end
		step.sound.Pos = self.Pos;
		if step.frames then
			local factor = math.min((elapsed - step.prepare) / (step.after * 0.94), 1);
			self.Frame = math.floor(step.frames[1] + (step.frames[2] - step.frames[1]) * factor * factor + 0.5);
		end
		if elapsed > step.prepare + step.after then
			self.LoadTimer:Reset();
			self.LoadSoundPlayed = false;
			setLoadStep(self, self.LoadStep + 1);
			if self.LoadStep > #self.LoadSteps then
				setLoadStep(self, 1);
				self.LoadStance = nil;
				self.BaseReloadTime = 1;
			end
		end
	end
	return target;
end

function Update(self)
	local parent = self:GetRootParent();
	parent = IsAHuman(parent) and ToAHuman(parent) or nil;
	
	-- Firing. FiredFrame is about the shot let off at the end of the last update.
	local fired = self.FiredFrame;
	local trigger = self:IsActivated();
	self:Deactivate();
	if fired then
		setLoadStep(self, 1);
		self.Frame = self.EmptyFrame;
		kick(self, self.RecoilStrength);
		if self.OnFired then
			self.OnFired(self, parent);
		end
	end
	local loaded = self.Magazine and self.Magazine.RoundCount > 0;
	if not parent or not loaded then
		self.FirePending = false;
	elseif trigger and not self.TriggerHeld and not self.FirePending then
		self.FirePending = true;
		self.FireDelayTimer:Reset();
		if self.PreSound then
			self.PreSound:Play(self.Pos);
		end
		if self.OnTrigger then
			self.OnTrigger(self, parent);
		end
		kick(self, self.TriggerRecoil);
	end
	self.TriggerHeld = trigger;
	if self.FirePending and self.FireDelayTimer:IsPastSimMS(self.FireDelay) then
		self.FirePending = false;
		self:Activate();
	end
	
	-- Loading
	local rotationTarget = 0;
	if parent and self:IsReloading() then
		rotationTarget = updateLoading(self);
	elseif not self:IsReloading() then
		if self.WasLoading then
			-- Either done or interrupted
			self.WasLoading = false;
			setLoadStep(self, self.LoadSteps[self.LoadStep].resume or self.LoadStep);
		end
		if loaded and not self:IsActivated() then
			self.Frame = self.LoadedFrame;
			if self.FirePending and self.FiringFrames then
				self.Frame = math.floor(self.LoadedFrame * (1 - math.pow(math.min(self.FireDelayTimer.ElapsedSimTimeMS / self.FiringFrames, 1), 2)) + 0.5);
			end
		elseif self.LoadStep == 1 then
			self.Frame = self.EmptyFrame;
		end
	end
	
	if self.OnUpdate then
		self.OnUpdate(self, parent);
	end
	
	-- Animation
	if parent then
		local turn = self.RotAngle - self.LastRotAngle;
		turn = (turn + math.pi) % (math.pi * 2) - math.pi;
		if self.HFlipped ~= self.LastHFlipped then
			turn = 0;
		end
		self.LastRotAngle = self.RotAngle;
		self.LastHFlipped = self.HFlipped;
		
		local delta = TimerMan.DeltaTimeSecs;
		self.VerticalAnim = self.VerticalAnim / (1 + delta * 15);
		self.RecoilStr = self.RecoilStr / (1 + delta * 8 * self.RecoilDamping);
		if self.RecoilStr < 0.01 then
			self.RecoilStr = 0;
		end
		self.RecoilPhase = (self.RecoilPhase + self.RecoilStr * delta) % (math.pi * 8);
		local str2 = self.RecoilStr * self.RecoilStr;
		local recoil = (math.sin(self.RecoilPhase) * 0.05 + math.sin(self.RecoilPhase * 0.5) * 0.01 + math.sin(self.RecoilPhase * 0.25) * 0.05) * str2;
		recoil = math.max(math.min(recoil, self.RecoilMax), -self.RecoilMax);
		
		rotationTarget = rotationTarget - turn / delta * self.FlipFactor * 4 + recoil;
		self.Rotation = (self.Rotation + rotationTarget * delta * self.RotationSpeed) / (1 + delta * self.RotationSpeed);
		self.InheritedRotAngleOffset = math.rad(self.Rotation);
		
		self.SharpLength = self:IsReloading() and 0 or math.max(self.IdleSharpLength - self.RecoilStr * 3 - math.abs(recoil), 0);
		local bump = Vector(0, 5 * self.VerticalAnim);
		self.StanceOffset = (self.LoadStance or self.IdleStanceOffset) + bump;
		self.SharpStanceOffset = (self.LoadStance or self.IdleSharpStanceOffset) + bump;
	end
end
