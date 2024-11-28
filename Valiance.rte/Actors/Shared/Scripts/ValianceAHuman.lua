-- Valiance AHuman functionality like foley sounds, jumping, sprinting, and VO.
-- Tightly integrated with CompliSound ActorMovementSounds.

function Create(self)
	self.ValianceAHumanJumpTimer = Timer();
	self.ValianceAHumanJumpDelay = 400;
	self.ValianceAHumanJumpStrength = self.ValianceAHumanJumpStrength or 1.5;

	self.ValianceAHumanSprintAndWalkDifference = self.ValianceAHumanSprintMultiplier - self.ValianceAHumanWalkMultiplier;
	self.ValianceAHumanCurrentMoveMultiplier = 1;
	
	self.ValianceAHumanLimbPathDefaultSpeed = self:GetLimbPathTravelSpeed(Actor.WALK);
	
	self.ValianceAHumanDefaultWalkRotAngleTarget = self:GetRotAngleTarget(Actor.WALK);
	
	self.CompliSoundActorStepCallback = function (self)
		if self.CompliSoundActorSprinting then
			if self.ValianceAHumanFoleySounds.Sprint then
				self.ValianceAHumanFoleySounds.Sprint.Volume = (self.ValianceAHumanCurrentMoveMultiplier - self.ValianceAHumanWalkMultiplier) / (self.ValianceAHumanSprintAndWalkDifference)
				self.ValianceAHumanFoleySounds.Sprint:Play(self.Pos);
			end
			if self.ValianceAHumanFoleySounds.Walk then
				self.ValianceAHumanFoleySounds.Walk.Volume = 1 - self.ValianceAHumanFoleySounds.Sprint.Volume;
				self.ValianceAHumanFoleySounds.Walk:Play(self.Pos);
			end
		else
			if self.ValianceAHumanFoleySounds.Walk then
				self.ValianceAHumanFoleySounds.Walk.Volume = 1;
				if self.CompliSoundActorCrouching then
					self.ValianceAHumanFoleySounds.Walk.Volume = 0.4;
				end
				self.ValianceAHumanFoleySounds.Walk:Play(self.Pos);
			end		
		end
	end
	
	-- Sure, theoretically we're already telling CompliSound to jump, but... neater this way
	self.CompliSoundActorJumpCallback = function (self)
		if self.ValianceAHumanFoleySounds.Jump then
			self.ValianceAHumanFoleySounds.Jump:Play(self.Pos);
		end
	end
	
	self.CompliSoundActorLandCallback = function (self)
		if self.ValianceAHumanFoleySounds.Land then
			self.ValianceAHumanFoleySounds.Land:Play(self.Pos);
		end		
	end

	self.CompliSoundActorProneCallback = function (self)
		if self.ValianceAHumanFoleySounds.Prone then
			self.ValianceAHumanFoleySounds.Prone:Play(self.Pos);
		end		
	end
	
	self.CompliSoundActorCrawlCallback = function (self)
		if self.ValianceAHumanFoleySounds.Crawl then
			self.ValianceAHumanFoleySounds.Crawl:Play(self.Pos);
		end		
	end
	
	self.CompliSoundActorImpactLightCallback = function (self)
		if self.ValianceAHumanFoleySounds.ImpactLight then
			self.ValianceAHumanFoleySounds.ImpactLight:Play(self.Pos);
		end		
	end
	
	self.CompliSoundActorImpactHeavyCallback = function (self)
		if self.ValianceAHumanFoleySounds.ImpactHeavy then
			self.ValianceAHumanFoleySounds.ImpactHeavy:Play(self.Pos);
		end				
	end
	
end

function ThreadedUpdate(self)
	local isPlayerControlled = self:IsPlayerControlled();
	for soundType, soundContainer in pairs(self.ValianceAHumanFoleySounds) do
		soundContainer.Pos = self.Pos;
	end

	self.CompliSoundActorPlayJumpSound = false;
	local controller = self:GetController();
	local crouching = controller:IsState(Controller.BODY_WALKCROUCH)
	local proning = controller:IsState(Controller.BODY_PRONE)
	local moving = controller:IsState(Controller.MOVE_LEFT) or controller:IsState(Controller.MOVE_RIGHT);
	
	-- Crouching/standing
	if (crouching and not self.ValianceAHumanCrouching) and self.CompliSoundActorMoveSoundTimer:IsPastSimMS(500) then
		self.ValianceAHumanCrouching = true;
		self.ValianceAHumanFoleySounds.Crouch:Play(self.Pos);
		self.CompliSoundActorMoveSoundTimer:Reset();
	elseif (self.ValianceAHumanCrouching and not crouching) then
		self.ValianceAHumanCrouching = false;
		if self.CompliSoundActorMoveSoundTimer:IsPastSimMS(500) then
			self.ValianceAHumanFoleySounds.Stand:Play(self.Pos);
			self.CompliSoundActorMoveSoundTimer:Reset();
		end
	end
	
	-- Proning/standing
	if (proning and not self.ValianceAHumanProning) and self.CompliSoundActorMoveSoundTimer:IsPastSimMS(500) then
		self.ValianceAHumanProning = true;
		self.ValianceAHumanFoleySounds.ProneStart:Play(self.Pos);
		self.CompliSoundActorMoveSoundTimer:Reset();
	elseif (self.ValianceAHumanProning and not proning) then
		self.ValianceAHumanProning = false;
		if self.CompliSoundActorMoveSoundTimer:IsPastSimMS(500) then
			self.ValianceAHumanFoleySounds.Stand:Play(self.Pos);
			self.CompliSoundActorMoveSoundTimer:Reset();
		end
	end
	
	-- Jumping
	if controller:IsState(Controller.BODY_JUMPSTART) == true and controller:IsState(Controller.BODY_CROUCH) == false and self.ValianceAHumanJumpTimer:IsPastSimMS(self.ValianceAHumanJumpDelay) and not self.CompliSoundActorIsJumping and not self.CompliSoundActorWasInAir then
		if (isPlayerControlled and self.CompliSoundActorFootContacts[1] == true or self.CompliSoundActorFootContacts[2] == true) or self.CompliSoundActorWasInAir == false then
			local jumpStrength = sprinting and self.ValianceAHumanJumpStrength * 2 or self.ValianceAHumanJumpStrength;
			local jumpVec = Vector(0, -self.ValianceAHumanJumpStrength)
			local jumpWalkX = 3
			if controller:IsState(Controller.MOVE_LEFT) == true then
				jumpVec.X = -jumpWalkX
			elseif controller:IsState(Controller.MOVE_RIGHT) == true then
				jumpVec.X = jumpWalkX
			end
			
			if math.abs(self.Vel.X) > jumpWalkX * 2.0 then
				self.Vel = Vector(self.Vel.X, self.Vel.Y + jumpVec.Y)
			else
				self.Vel = Vector(self.Vel.X + jumpVec.X, self.Vel.Y + jumpVec.Y)
			end
			self.ValianceAHumanJumpTimer:Reset()
			self.CompliSoundActorPlayJumpSound = true;
		end
	end
	
	-- Sprinting
	if self.CompliSoundActorSprinting and self.Vel.Magnitude > 1 then
	
		-- Acceleration
		self:SetRotAngleTarget(AHuman.RUN, self.ValianceAHumanDefaultWalkRotAngleTarget + (self.ValianceAHumanSprintingRotAngleOffset) * (self.ValianceAHumanCurrentMoveMultiplier - self.ValianceAHumanWalkMultiplier) / (self.ValianceAHumanSprintAndWalkDifference));
		
		if self.ValianceAHumanCurrentMoveMultiplier < self.ValianceAHumanSprintMultiplier then
			self.ValianceAHumanCurrentMoveMultiplier = self.ValianceAHumanCurrentMoveMultiplier + TimerMan.DeltaTimeSecs * self.ValianceAHumanAccelerationFactor;
			if self.ValianceAHumanCurrentMoveMultiplier > self.ValianceAHumanSprintMultiplier then
				self.ValianceAHumanCurrentMoveMultiplier = self.ValianceAHumanSprintMultiplier;
			end
		end

		--self:SetLimbPathTravelSpeed(Actor.RUN, self.ValianceAHumanLimbPathDefaultSpeed * self.ValianceAHumanCurrentMoveMultiplier);
		
		self:GetLimbPath(AHuman.FGROUND, Actor.RUN).BaseTravelSpeedMultiplier = self.ValianceAHumanCurrentMoveMultiplier;
		self:GetLimbPath(AHuman.BGROUND, Actor.RUN).BaseTravelSpeedMultiplier = self.ValianceAHumanCurrentMoveMultiplier;
	else
		-- Slowing down
		if self.ValianceAHumanCurrentMoveMultiplier > self.ValianceAHumanWalkMultiplier then
			self.ValianceAHumanCurrentMoveMultiplier = self.ValianceAHumanCurrentMoveMultiplier - TimerMan.DeltaTimeSecs * self.ValianceAHumanDecelerationFactor;
			if self.ValianceAHumanCurrentMoveMultiplier < self.ValianceAHumanWalkMultiplier then
				self.ValianceAHumanCurrentMoveMultiplier = self.ValianceAHumanWalkMultiplier;
			end
		end
		
		if not moving then
			self.ValianceAHumanCurrentMoveMultiplier = self.ValianceAHumanWalkMultiplier;
		end
		
		--self:SetLimbPathTravelSpeed(Actor.WALK, self.ValianceAHumanLimbPathDefaultSpeed * self.ValianceAHumanCurrentMoveMultiplier);
		
		self:GetLimbPath(AHuman.FGROUND, Actor.WALK).BaseTravelSpeedMultiplier = self.ValianceAHumanCurrentMoveMultiplier;
		self:GetLimbPath(AHuman.BGROUND, Actor.WALK).BaseTravelSpeedMultiplier = self.ValianceAHumanCurrentMoveMultiplier;
	end
end