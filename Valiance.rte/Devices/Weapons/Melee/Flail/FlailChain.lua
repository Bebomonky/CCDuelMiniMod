-- Swinging chain and ball for the Flail. Ported from the original Mordhau mod.
-- Purely visual (and audible): hits are done by the rays in FlailMordhauStats.lua, which reach as far as the ball does.
-- The links and the ball are Attachables defined in Flail.ini. This script simulates a short rope from the tip of the handle and moves them along it.
-- Needs to be listed after MordhauSystem.lua in the .ini.

-- How far above the weapon's Pos the tip of the handle is, for each frame. The handle turns towards the camera and back.
local tipLengths = {[0] = 8, 7, 5, 2, 0, -4, -9, -3, 1, 3, 6, 7, 6, 3, 1, -3, -9};

local function GetTip(self)
	return self.Pos + Vector(0, -(tipLengths[self.Frame] or 8)):RadRotate(self.RotAngle);
end

local function MoveVolume(sound, target, up, down)
	local step = target > sound.Volume and up or down;
	local change = target - sound.Volume;
	sound.Volume = math.max(0, sound.Volume + math.max(-step, math.min(step, change * step * 10)));
end

function Create(self)
	self.ChainLinkLength = 3;
	self.ChainBallMass = 3;
	self.ChainLastTip = GetTip(self);
	self.ChainSegments = {};

	local ball;
	for attachable in self.Attachables do
		if attachable.PresetName == "Flail Chain Valiance" then
			attachable.Frame = #self.ChainSegments % 2;
			table.insert(self.ChainSegments, {UniqueID = attachable.UniqueID, Pos = GetTip(self), Vel = Vector(0, 0), Mass = 1});
		elseif attachable.PresetName == "Flail Ball Valiance" then
			ball = {UniqueID = attachable.UniqueID, Pos = GetTip(self), Vel = Vector(0, 0), Mass = self.ChainBallMass};
		end
	end
	if ball then
		table.insert(self.ChainSegments, ball);
	end

	self.ChainLoopSound = CreateSoundContainer("Chain Loop Valiance Flail", "Valiance.rte");
	self.ChainLoopSound.Volume = 0;
	self.ChainSwingSound = CreateSoundContainer("Chain Swing Loop Valiance Flail", "Valiance.rte");
	self.ChainSwingSound.Volume = 0;
	self.ChainSoundRetryTimer = Timer();
end

function OnAttach(self, newParent)
	-- Pull the chain along instead of whipping it in from wherever we were last
	self.ChainNeedsReset = true;
end

function OnDetach(self)
	-- Nothing updates us while in an inventory, so don't leave any loops running
	self.ChainLoopSound:Stop(-1);
	self.ChainSwingSound:Stop(-1);
	self.ChainLoopSound.Volume = 0;
	self.ChainSwingSound.Volume = 0;
end

function Update(self)
	local deltaTime = TimerMan.DeltaTimeSecs;
	local tip = GetTip(self);
	local tipMovement = SceneMan:ShortestDistance(self.ChainLastTip, tip, SceneMan.SceneWrapsX);

	-- Freshly equipped, flipped or teleported: hang from the tip right away
	if self.ChainNeedsReset or tipMovement.Magnitude > 40 then
		self.ChainNeedsReset = false;
		tipMovement = Vector(0, 0);
		for i, segment in ipairs(self.ChainSegments) do
			segment.Pos = tip + Vector(0, self.ChainLinkLength * i);
			segment.Vel = Vector(0, 0);
		end
	end

	-- While striking, the swing throws the chain straight out
	local phase = self.CurrentPhaseData;
	local striking = phase and phase.canBeBlocked;
	local outwards = Vector(0, -1):RadRotate(self.RotAngle);

	local anchor = tip;
	local lastSegment;
	local totalSpeed = 0;
	for i, segment in ipairs(self.ChainSegments) do
		local vel = (segment.Vel + SceneMan.GlobalAcc * deltaTime) / (1 + deltaTime);
		if striking then
			vel = vel + outwards * (400 * deltaTime);
		end

		-- Neighbouring links drag each other along
		if lastSegment then
			local fromLast = deltaTime * lastSegment.Mass * 10;
			local toLast = deltaTime * segment.Mass * 10;
			lastSegment.Vel = (lastSegment.Vel + vel * toLast) / (1 + toLast);
			vel = (vel + lastSegment.Vel * fromLast) / (1 + fromLast);
		else
			vel = vel + tipMovement;
		end

		-- Move, then keep it within one link of whatever it hangs from
		local difference = SceneMan:ShortestDistance(anchor, segment.Pos + vel * GetPPM() * deltaTime, SceneMan.SceneWrapsX);
		local stretch = math.max(difference.Magnitude - self.ChainLinkLength + 1, 0) * 2;
		vel = vel - difference.Normalized * (math.min(stretch * stretch, 140) * deltaTime);
		if difference.Magnitude > self.ChainLinkLength then
			difference:SetMagnitude(self.ChainLinkLength);
			-- A taut link can't keep flying outwards
			local direction = difference.Normalized;
			local outwardSpeed = vel.X * direction.X + vel.Y * direction.Y;
			if outwardSpeed > 0 and not striking then
				vel = vel - direction * (outwardSpeed * math.min(1, deltaTime * 20));
			end
		end

		segment.Pos = anchor + difference;
		segment.Vel = vel;

		local mo = MovableMan:FindObjectByUniqueID(segment.UniqueID);
		if mo then
			mo.Pos = Vector(segment.Pos.X, segment.Pos.Y);
			mo.RotAngle = difference.AbsRadAngle;
		end

		anchor = segment.Pos;
		lastSegment = segment;
		totalSpeed = totalSpeed + vel.Magnitude;
	end
	self.ChainLastTip = tip;

	-- Rattle with overall movement, whirr with the speed of the ball
	if lastSegment then
		local rattle = math.min(1, math.max(totalSpeed / #self.ChainSegments - 4, 0) * 0.15);
		local whirr = math.min(1, math.max(0, lastSegment.Vel.Magnitude - self.Vel.Magnitude - 2) / 12);
		local startedSound = false;
		for _, entry in ipairs({{self.ChainLoopSound, rattle, 1, 0.8}, {self.ChainSwingSound, whirr, 10, 3}}) do
			local sound = entry[1];
			MoveVolume(sound, entry[2], entry[3] * deltaTime, entry[4] * deltaTime);
			sound.Pos = self.Pos;
			sound.Pitch = math.min(1, math.max(0.9, entry[2]));
			if sound.Volume > 0.01 then
				-- A sound can take a moment to load, so don't retry every single frame
				if self.ChainSoundRetryTimer:IsPastRealMS(200) and not sound:IsBeingPlayed() then
					sound:Play(self.Pos);
					startedSound = true;
				end
			elseif sound:IsBeingPlayed() then
				sound:Stop(-1);
			end
		end
		if startedSound then
			self.ChainSoundRetryTimer:Reset();
		end
	end
end

function Destroy(self)
	if self.ChainLoopSound then
		self.ChainLoopSound:Stop(-1);
		self.ChainSwingSound:Stop(-1);
	end
end
