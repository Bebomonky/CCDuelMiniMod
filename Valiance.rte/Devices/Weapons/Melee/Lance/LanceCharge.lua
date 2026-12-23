-- Couched charge for the Lance. Lowers it by itself once the holder runs fast enough, like the original Mordhau mod did.
-- Plays the "Charge PhaseSet" from LanceMordhauStats.lua, which holds its attack phase for as long as self.LanceCharging is true.
-- Speeds are in m/s, forwards only. For reference, fighters walk at around 2 and sprint at 3 to 4.5.
-- Needs to be listed after MordhauSystem.lua in the .ini.

function Create(self)
	-- Speed needed to lower the lance, and speed below which it's raised again
	self.LanceLowerSpeed = 2.3;
	self.LanceRaiseSpeed = 1.6;
	-- From this speed on it's a mounted charge: full damage like in the original Mordhau mod, and the lance runs straight through people
	-- instead of being stopped by the first one. Not reachable on foot.
	self.LanceRunThroughSpeed = 10;
	-- Time in MS after a charge ends before the lance can be lowered again
	self.LanceChargeCooldown = 1000;
	-- Won't lower with an enemy this close in front, in pixels: the tip would come down behind their guard and couldn't be blocked
	self.LanceRoomNeeded = 75;
	
	self.LanceSpeed = 0;
	self.LanceCharging = false;
	self.LanceChargeTimer = Timer();
	self.LanceChargeTimer.ElapsedSimTimeMS = self.LanceChargeCooldown;
end

function hasRoomToLower(self)
	for actor in MovableMan.Actors do
		-- Horses that nobody's riding don't matter
		if actor.Team ~= self.Parent.Team and not (actor:NumberValueExists("Valiance_Horse") and not actor:NumberValueExists("Valiance_HorseRider")) then
			local offset = SceneMan:ShortestDistance(self.Parent.Pos, actor.Pos, SceneMan.SceneWrapsX);
			if offset.Magnitude < self.LanceRoomNeeded and offset.X * self.Parent.FlipFactor >= 0 then
				return false;
			end
		end
	end
	return true;
end

function OnDetach(self)
	self.LanceSpeed = 0;
	self.LanceCharging = false;
end

function Update(self)
	if not self.Parent then
		return;
	end
	
	-- Smoothed, so that footsteps and bumps don't make the lance go up and down
	local speed = self.Parent.Vel.X * self.Parent.FlipFactor;
	self.LanceSpeed = self.LanceSpeed + (speed - self.LanceSpeed) * math.min(1, TimerMan.DeltaTimeSecs * 6);
	
	if self.PlayingPhaseSet then
		if self.PhaseSets[self.CurrentPhaseSet].Name == "Charge PhaseSet" then
			local stopped = self.PhaseSetWasBlocked or self.PhaseSetWasInterruptedByTerrain or (next(self.HitMOTable) and self.LanceSpeed < self.LanceRunThroughSpeed);
			if stopped or self.LanceSpeed < self.LanceRaiseSpeed then
				self.LanceCharging = false;
			end
			self.LanceChargeTimer:Reset();
		else
			self.LanceCharging = false;
		end
	else
		self.LanceCharging = false;
		if self.LanceSpeed > self.LanceLowerSpeed and self.LanceChargeTimer:IsPastSimMS(self.LanceChargeCooldown) and self.FlinchCooldownTimer:IsPastSimMS(self.FlinchCooldown) and hasRoomToLower(self) then
			-- Same as MordhauSystem's playPhaseSet, which we can't reach from here
			self.LanceCharging = true;
			self.CurrentPhaseSet = self.PhaseSetIndexForName["Charge PhaseSet"];
			self.CurrentPhase = 1;
			self.CurrentPhaseData = nil;
			-- Not a real input, but it can't be nil: MordhauSystem would take "no input" as a repeat of it and combo right away
			self.CurrentPhaseSetInput = "Charge PhaseSet";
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
			self.SyncedMessageActorAboutPhaseSet = true;
			self:RequestSyncedUpdate();
		end
	end
end
