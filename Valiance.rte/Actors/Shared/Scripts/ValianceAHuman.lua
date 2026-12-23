-- Valiance AHuman functionality like foley sounds, jumping, sprinting, and VO.
-- Tightly integrated with CompliSound ActorMovementSounds.

function CreateVoiceSoundEffect(self, soundContainer, priority, canOverridePriority)
	-- The dead don't talk. Their last cry is played by the killing blow, in ThreadedUpdate
	if self.Health <= 0 then
		return;
	end
	if canOverridePriority == nil then
		canOverridePriority = false;
	end
	local usingPriority
	if canOverridePriority == false then
		usingPriority = priority - 1;
	else
		usingPriority = priority;
	end
	if self.Head and soundContainer ~= nil then
		if self.ValianceAHumanVoiceSound then
			if self.ValianceAHumanVoiceSound:IsBeingPlayed() then
				if self.ValianceAHumanLastVoicePriority <= usingPriority then
					self.ValianceAHumanVoiceSound:Stop();
					self.ValianceAHumanVoiceSound = soundContainer;
					soundContainer:Play(self.Pos)
					self.ValianceAHumanLastVoicePriority = priority;
					return true;
				end
			else
				self.ValianceAHumanVoiceSound = soundContainer;
				soundContainer:Play(self.Pos)
				self.ValianceAHumanLastVoicePriority = priority;
				return true;
			end
		else
			self.ValianceAHumanVoiceSound = soundContainer;
			soundContainer:Play(self.Pos)
			self.ValianceAHumanLastVoicePriority = priority;
			return true;
		end
	end
end

function OnMessage(self, message, object)
	if message == "Mordhau_ActorPhaseSetPlayInfo" then
		self.ValianceAHumanFoleySounds.AttackWindup:Play(self.Pos);
		self.ValianceAHumanWindingUpAttack = true;
		
		if self.ValianceAHumanLightWeapons[object.weaponName] then
			self.ValianceAHumanWindingUpWeaponType = "Light";
		elseif self.ValianceAHumanMediumWeapons[object.weaponName] then
			self.ValianceAHumanWindingUpWeaponType = "Medium";
		elseif self.ValianceAHumanHeavyWeapons[object.weaponName] then
			self.ValianceAHumanWindingUpWeaponType = "Heavy";
		else
			self.ValianceAHumanWindingUpWeaponType = "Medium";
		end
	elseif message == "Mordhau_ActorPhaseEnteredInfo" then
		if self.ValianceAHumanWindingUpAttack and object.canBeBlocked then
			self.ValianceAHumanFoleySounds.Attack:Play(self.Pos);
			self.ValianceAHumanWindingUpAttack = false;
			
			if self.ValianceAHumanLowStamina then
				CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.Rage, 5, false);
			else	
				if self.ValianceAHumanWindingUpWeaponType == "Light" then
					CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.AttackLight, 3, false);
				elseif self.ValianceAHumanWindingUpWeaponType == "Medium" then
					CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.AttackMedium, 4, false);
				elseif self.ValianceAHumanWindingUpWeaponType == "Heavy" then
					CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.AttackLarge, 4, false);
				end
			end
		end
	elseif message == "Mordhau_ActorReceivedBlockableAttackInfo" then
		if object.blockType == "Parried" then
			return;
		elseif object.blockType == "Blocked" then
			if object.potentialStaminaDamage > 15 then
				CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.BlockMedium, 4, false);
			else
				CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.BlockLight, 4, false);
			end
		elseif object.blockType == "NoStaminaBlocked" then
			return;
		elseif object.blockType == "Disarmed" then
			CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.Disarmed, 4, true);
		end
	elseif message == "Valiance_CannotReload" then
		CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.CannotReload, 4, false);
	elseif message == "Valiance_MoveShout" then
		-- Kicks, punches and charges. Not everyone has an extreme one
		CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds[object] or self.ValianceAHumanVOSounds.AttackLarge, 3, false);
	elseif message == "Valiance_Warcry" then
		local sounds = self.ValianceAHumanVOSounds;
		CreateVoiceSoundEffect(self, sounds.Hold and math.random() < 0.34 and sounds.Hold or sounds.Warcry, 5, true);
	elseif message == "Valiance_Say" then
		-- See Moves/Callouts.lua. Not everyone has every line
		CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds[object.line], object.priority, false);
	elseif message == "Valiance_Cheer" then
		CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.Victory or self.ValianceAHumanVOSounds.Warcry, 5, true);
	end
end

function Create(self)
	self.ValianceAHumanJumpTimer = Timer();
	self.ValianceAHumanJumpDelay = 400;
	self.ValianceAHumanJumpStrength = self.ValianceAHumanJumpStrength or 1.5;

	self.ValianceAHumanSprintAndWalkDifference = self.ValianceAHumanSprintMultiplier - self.ValianceAHumanWalkMultiplier;
	self.ValianceAHumanCurrentMoveMultiplier = 1;
	
	self.ValianceAHumanLimbPathDefaultSpeed = self:GetLimbPathTravelSpeed(Actor.WALK);
	
	self.ValianceAHumanDefaultWalkRotAngleTarget = self:GetRotAngleTarget(Actor.WALK);
	
	self.CompliSoundActorStepCallback = function (self)
		local volumeMult = self.CompliSoundStepsTakenThisInput >= 2 and 1.0 or 0.25;
		
		if self.CompliSoundActorSprinting then
			if self.ValianceAHumanFoleySounds.Sprint then
				self.ValianceAHumanFoleySounds.Sprint.Volume = (self.ValianceAHumanCurrentMoveMultiplier - self.ValianceAHumanWalkMultiplier) / (self.ValianceAHumanSprintAndWalkDifference) * volumeMult;
				self.ValianceAHumanFoleySounds.Sprint:Play(self.Pos);
			end
			if self.ValianceAHumanFoleySounds.Walk then
				self.ValianceAHumanFoleySounds.Walk.Volume = (1 - self.ValianceAHumanFoleySounds.Sprint.Volume) * volumeMult;
				self.ValianceAHumanFoleySounds.Walk:Play(self.Pos);
			end
		else
			if self.ValianceAHumanFoleySounds.Walk then
				self.ValianceAHumanFoleySounds.Walk.Volume = 1 * volumeMult;
				if self.CompliSoundActorCrouching then
					self.ValianceAHumanFoleySounds.Walk.Volume = 0.4 * volumeMult;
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
	
	self.ValianceAHumanLightWeapons = {};
	self.ValianceAHumanLightWeapons["Shortsword"] = true;
	self.ValianceAHumanLightWeapons["Axe"] = true;
	self.ValianceAHumanLightWeapons["Peasant Pan"] = true;
	self.ValianceAHumanLightWeapons["Sawn-off Charleville Club"] = true;
	
	self.ValianceAHumanMediumWeapons = {};
	self.ValianceAHumanMediumWeapons["Longsword"] = true;
	self.ValianceAHumanMediumWeapons["Flail"] = true;
	self.ValianceAHumanMediumWeapons["Peasant Fork"] = true;
	self.ValianceAHumanMediumWeapons["Peasant Shovel"] = true;
	
	self.ValianceAHumanHeavyWeapons = {};
	self.ValianceAHumanHeavyWeapons["Greatsword"] = true;
	self.ValianceAHumanHeavyWeapons["Halberd"] = true;
	self.ValianceAHumanHeavyWeapons["Maul"] = true;
	self.ValianceAHumanHeavyWeapons["Greataxe"] = true;
	self.ValianceAHumanHeavyWeapons["Lance"] = true;
	self.ValianceAHumanHeavyWeapons["Charleville Club"] = true;
	self.ValianceAHumanHeavyWeapons["Peasant Club"] = true;
	
	-- Here so it's not nil
	self.ValianceAHumanVoiceSound = self.ValianceAHumanVOSounds.PainSpoken;
	
	self.ValianceAHumanLastHealth = self.Health;
	self.ValianceAHumanLastWoundCount = 0;
	-- How long ago they were last wounded
	self.ValianceAHumanWoundTimer = Timer();
	
	self.ValianceAHumanHasFGArm = self.FGArm and true or false;
	self.ValianceAHumanHasBGArm = self.BGArm and true or false;
	self.ValianceAHumanHasFGLeg = self.FGLeg and true or false;
	self.ValianceAHumanHasBGLeg = self.BGLeg and true or false;
end

function ThreadedUpdate(self)
	self.ValianceAHumanVoiceSound.Pos = self.Pos;
	
	if self.ValianceAHumanVoiceSound:IsBeingPlayed() and not self.Head then
		self.ValianceAHumanVoiceSound:Stop(-1);
	end

	local isPlayerControlled = self:IsPlayerControlled();
	for soundType, soundContainer in pairs(self.ValianceAHumanFoleySounds) do
		soundContainer.Pos = self.Pos;
	end
	
	--
	--
	-- Health
	if self.WoundCount > self.ValianceAHumanLastWoundCount then
		self.ValianceAHumanWoundTimer:Reset();
	end
	self.ValianceAHumanLastWoundCount = self.WoundCount;
	if self.Health <= 0 then
		if self.ValianceAHumanLastHealth > 0 then
			-- Killed: cut off whatever was being said for one last cry
			self.ValianceAHumanVoiceSound:Stop(-1);
			if self.Head then
				self.ValianceAHumanVoiceSound = self.ValianceAHumanVOSounds.Death or self.ValianceAHumanVOSounds.PainSerious;
				self.ValianceAHumanVoiceSound:Play(self.Pos);
			end
		end
		self.ValianceAHumanLastHealth = self.Health;
	elseif self.Health < self.ValianceAHumanLastHealth then
		local doGenericPain = true;
		
		if self.ValianceAHumanHasFGArm and not self.FGArm then
			self.ValianceAHumanHasFGArm = false;
			doGenericPain = false;
			CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.LostArm, 8, true);
		elseif self.ValianceAHumanHasBGArm and not self.BGArm then
			self.ValianceAHumanHasBGArm = false;
			doGenericPain = false;
			CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.LostArm, 8, true);
		elseif self.ValianceAHumanHasFGLeg and not self.FGLeg then
			self.ValianceAHumanHasFGLeg = false;
			doGenericPain = false;
			CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.LostLeg, 8, true);
		elseif self.ValianceAHumanHasBGLeg and not self.BGLeg then
			self.ValianceAHumanHasBGLeg = false;
			doGenericPain = false;
			CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.LostLeg, 8, true);
		end
	
		if doGenericPain then
			if self.ValianceAHumanLastHealth - self.Health > 30 then
				CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.PainSerious, 8, true);
			elseif self.ValianceAHumanLastHealth - self.Health > 15 then
				CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.PainMedium, 5, false);
			elseif self.ValianceAHumanLastHealth - self.Health > 3 then
				-- Some warriors taunt instead now and then, but not about falling over
				if self.ValianceAHumanVOSounds.Unphased and not self.ValianceAHumanWoundTimer:IsPastSimMS(100) and math.random() < 0.05 then
					CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.Unphased, 5, false);
				else
					CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.PainLight, 3, false);
				end
			end
		end
		
		self.ValianceAHumanLastHealth = self.Health;
	end
	
	--
	--
	-- Weapon
	
	if self.EquippedItem and self.EquippedItem:NumberValueExists("Mordhau_BlockStaminaPercentage") then
		if self.EquippedItem:GetNumberValue("Mordhau_BlockStaminaPercentage") <= 0 then
			if not self.ValianceAHumanLowStamina then
				CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.StaminaDeplete, 4, true);
				self.ValianceAHumanLowStamina = true;
			else
				-- Won't replay, so will just come in when nothing else is playing or loop itself
				CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.NoStaminaLoop, 2, false);
			end
		elseif self.ValianceAHumanLowStamina then
			self.ValianceAHumanLowStamina = false;
			CreateVoiceSoundEffect(self, self.ValianceAHumanVOSounds.StaminaRecover, 4, false);
		end
	else
		self.ValianceAHumanLowStamina = false;
	end
	
	--
	--
	-- Movement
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
	if not self.ValianceRiding and not self.ValianceCrewing and controller:IsState(Controller.BODY_JUMPSTART) == true and controller:IsState(Controller.BODY_CROUCH) == false and self.ValianceAHumanJumpTimer:IsPastSimMS(self.ValianceAHumanJumpDelay) and not self.CompliSoundActorIsJumping and not self.CompliSoundActorWasInAir then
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

function Destroy(self)
	-- Gibbed or removed while saying something. A last cry may finish after the body has settled
	if self.ValianceAHumanVoiceSound and (self.Health > 0 or not self.Head) then
		self.ValianceAHumanVoiceSound:Stop(-1);
	end
end
