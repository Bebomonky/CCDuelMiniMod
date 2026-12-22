function Create(self)

	-----------------
	----------------- Mordhau system stats file
	-----------------
	
	-- Welcome to the Mordhau system.
	
	-- After reading through all the comments here, you should make sure your weapon has:
	-- At least one attack-oriented PhaseSet
	-- A blocking PhaseSet
	-- A being-parried reaction PhaseSet of sane length
	
	-- attackType convention:
	
	-- Slash (referring to motion, not necessarily sharp strikes)
	-- Stab (referring to motion, not necessarily piercing strikes)
	
	-- "Heavy" anywhere in attackType will play HeavyBlockAdd

	-----------------
	----------------- General
	-----------------	
	
	-- Whether to enable debug draws and console logs or not.
	self.DebugInfo = false;

	-- Easing functions. They have to be here so they're defined by the time you use them in reload phases.
	self.EaseLinear = function (x)
		return x;
	end
	self.EaseOutCubic = function (x)
		return 1 - math.pow(1 - x, 3);
	end
	self.EaseInOutCubic = function (x)
		return x < 0.5 and 4 * x * x * x or 1 - math.pow(-2 * x + 2, 3) / 2;
	end
	self.EaseInCirc = function (x)
		return 1 - math.sqrt(1 - math.pow(x, 2));
	end
	
	-----------------
	----------------- Melee
	-----------------
	
	-- Whether this weapon stops enemy attacks when it hits or not.
	self.FlinchesOnHit = true;
	
	-- Lockout in MS from doing anything but block input after being flinched by being hit by melee.
	self.FlinchCooldown = 500;	
	-- Lockout in MS from doing anything but block input after being parried. This ticks along during Parried Reaction, so if
	-- it is shorter than the PhaseSet itself it may become irrelevant.
	self.ParryCooldown = 500;
	
	-- A global damage multiplier. Should be kept at 1 most of the time unless you're doing something strange.
	-- Both Damage and woundDamageMultiplier remain at a minimum of 1.0 (unless your woundDamageMultiplier to begin with is lower than 1.0)
	self.GlobalDamageMultiplier = 1.0;
	
	-- Maximum blocking stamina. Set to less than 0 to disable the system.
	-- How much stamina an attack takes to block is 5 * Damage * woundDamageMultiplier.
	self.BlockStaminaMaximum = 100;
	-- Whether GripStrength on the holder's arm changes max stamina or not.
	self.BlockStaminaRespectGripStrength = true;
	-- The GripStrength required for 100% BlockStaminaMaximum, if RespectGripStrength is on. Note this isn't capped, so you can go above 100%.
	self.BlockStaminaExpectedGripStrength = 125;
	-- Multiplier for how much stamina damage is taken from any particular attack.
	self.BlockStaminaTakenDamageMultiplier = 1.0;	
	-- At this multiplier times BlockStaminaMaximum, blocking will cease to function or you will be disarmed, depending on the below setting.
	-- Parries always work.
	self.BlockStaminaFailureThresholdMultiplier = 0.2;
	-- Block stamina regeneration rate. Starts after 3000ms of not blocking anything.
	self.BlockStaminaRegenRate = 15.0;	
	-- Multiplier for BlockStaminaRegenRate while actively blocking (i.e. current phase is blocksAttacks)
	self.BlockStaminaBlockingRegenMultiplier = 1.5;
	-- Multiplier for incoming damage when being hit through an ineffective block.
	self.BlockStaminaNoStaminaDamageMultiplier = 0.5;
	-- Multiplier for how much stamina damage is taken from any particular parried attack.
	self.BlockStaminaParryDamageMultiplier = 0.25;
	-- Raw value to add to stamina when an attack is successfully parried.
	self.BlockStaminaParryReward = 0;
	-- Raw value to add to stamina when an attack is landed on an MO, whether it is blocked, parried, or anything else.
	self.BlockStaminaHitMOReward = 5;
	-- Whether to knock this weapon out of the holder's hands if it blocks an attack while under the failure threshold.
	self.BlockStaminaDisarmBelowThreshold = true;
	-- Raw stamina cost when block cancelling any attack. If this is above 0, attempting to block cancel without enough stamina won't work.
	self.BlockStaminaBlockCancelCost = 15;
	-- Whether to show weapon stamina above the holder, if player controlled. Recommended on.
	self.DrawBlockStaminaBar = false;
	-- Whether to show weapon stamina above the holder for AI as well. Does nothing if DrawBlockStaminaBar isn't on.
	self.DrawBlockStaminaBarForAI = false;
	
	-- Whether phases that can block attacks will also block bullets. If this is true, will turn off bullet collisions when not blocking.
	-- Leave false if you want MordhauSystem to not touch GetsHitByMOsWhileHeld.
	self.CanBlockBullets = true;
	-- If this is true, parried bullets will be nullified and not hurt the weapon. Does not require CanBlockBullets.
	-- Leave false if you want MordhauSystem to not touch GetsHitByMOsWhileHeld.
	self.CanParryBullets = true;
	-- Intended GibWoundLimit. Save/loading coupled with potential wound manipulation can mess up the internal counter, so we need this.
	-- Note that the "fake" gib wound limit is 999, so your weapon is not nigh invincible (unless you change it yourself)
	self.RealGibWoundLimit = 25;
	
	-----------------
	----------------- Animation
	-----------------
	
	-- Frame to return to when no PhaseSet is being played. Will be set instantly on any interruptions.
	self.IdleFrame = 0;
	
	-- Rotation speed when not playing any PhaseSets and merely idling.
	-- 1 is perfect snapping, so use a smaller value.
	self.IdleRotationSpeed = 0.2;

	-- Rotation target when not playing any PhaseSets and merely idling.
	self.IdleRotation = -15;

	-- Angular velocity (animation-wise) to add when blocking an attack.
	self.BlockAngVel = 20;
	
	-----------------
	----------------- Sounds and FX
	-----------------
	
	-- The below is all recommended defaults. What you will likely want to do is change the sounds, and optionally the GFX.
	-- Nilling anything here is safe and the GFX/SFX simply won't happen if it's non-existent, but rather than nilling
	-- you should simply define duplicates for all of these defaults (unless you rewrite the FX functions yourself).
	
	-- This function is predefined in MordhauSystem and runs when hitting a target to decide which GFX and sounds are appropriate.
	-- It has the signature (self, hitTargetMO, absoluteHitPos) and does both the detecting and the spawning/playing.
	-- You can override it here and do your own thing if you want.
	self.HitMOFXFunction = function (self, hitTarget, hitPos)
		-- Loose cloth takes no damage and falls apart at the first wound. Don't let it use up the swing: forget we hit this target, so we carry on into whatever is behind it.
		if hitTarget.DamageMultiplier == 0 and hitTarget.GibWoundLimit == 1 and IsAttachable(hitTarget) and not IsHeldDevice(hitTarget) then
			self.HitMOTable[hitTarget:GetRootParent().UniqueID] = nil;
			return;
		end

		local hitType;		
		local woundName = hitTarget:GetEntryWoundPresetName();
		local material = hitTarget.Material.PresetName;
		
		if string.find(woundName,"Flesh") then
			hitType = "Flesh";
		else
			hitType = "Metal";
		end
		
		if hitType == "Flesh" then
			local effect = self.HitGFX.Flesh:Clone();
			effect.Pos = self.LastHitTargetPosition;
			MovableMan:AddParticle(effect);
			effect:GibThis();			
		
			if self.CurrentPhaseData and self.CurrentPhaseData.attackType == "Stab" and self.HitSFX.StabFlesh then
				self.HitSFX.StabFlesh:Play(self.Pos);
			elseif self.HitSFX.SlashFlesh then
				self.HitSFX.SlashFlesh:Play(self.Pos);
			elseif self.HitSFX.Default then
				self.HitSFX.Default:Play(self.Pos);
			end
		else
			local effect = self.HitGFX.Metal:Clone();
			effect.Pos = self.LastHitTargetPosition;
			MovableMan:AddParticle(effect);
			effect:GibThis();			
					
		
			if self.CurrentPhaseData and self.CurrentPhaseData.attackType == "Stab" and self.HitSFX.StabMetal then
				self.HitSFX.StabMetal:Play(self.Pos);
			elseif self.HitSFX.SlashMetal then
				self.HitSFX.SlashMetal:Play(self.Pos);
			elseif self.HitSFX.Default then
				self.HitSFX.Default:Play(self.Pos);
			end
		end
		
		if string.find(woundName,"Chain") then
			if self.HitSFX.ChainAdd then
				self.HitSFX.ChainAdd:Play(self.Pos);
			end
		end
		
		if string.find(woundName,"Plate") then
			if self.HitSFX.PlateAdd then
				self.HitSFX.PlateAdd:Play(self.Pos);
			end
		end
	end
	
	self.HitGFX = {};
	self.HitGFX.Default = CreateMOSRotating("CompliSound Mordhau Terrain Soft Effect", "0CompliSoundEmporium.rte");
	self.HitGFX.Concrete = CreateMOSRotating("CompliSound Mordhau Terrain Hard Effect", "0CompliSoundEmporium.rte");
	self.HitGFX.Dirt = CreateMOSRotating("CompliSound Mordhau Terrain Soft Effect", "0CompliSoundEmporium.rte");
	self.HitGFX.Sand = CreateMOSRotating("CompliSound Mordhau Terrain Soft Effect", "0CompliSoundEmporium.rte");
	self.HitGFX.SolidMetal = CreateMOSRotating("CompliSound Mordhau Terrain Hard Effect", "0CompliSoundEmporium.rte");	
	self.HitGFX.Flesh = CreateMOSRotating("CompliSound Mordhau Flesh Effect", "0CompliSoundEmporium.rte");
	self.HitGFX.Metal = CreateMOSRotating("CompliSound Mordhau Terrain Hard Effect", "0CompliSoundEmporium.rte");
	
	self.HitSFX = {};
	self.HitSFX.Default = CreateSoundContainer("CompliSound Mordhau Terrain Hit Concrete", "0CompliSoundEmporium.rte");
	self.HitSFX.SlashFlesh = CreateSoundContainer("Slash Flesh Valiance Flail", "Valiance.rte");
	self.HitSFX.SlashMetal = CreateSoundContainer("Slash Metal Valiance Flail", "Valiance.rte");
	self.HitSFX.StabFlesh = CreateSoundContainer("Slash Flesh Valiance Flail", "Valiance.rte");
	self.HitSFX.StabMetal = CreateSoundContainer("Slash Metal Valiance Flail", "Valiance.rte");
	self.HitSFX.Concrete = CreateSoundContainer("CompliSound Mordhau Terrain Hit Concrete", "0CompliSoundEmporium.rte");
	self.HitSFX.Dirt = CreateSoundContainer("CompliSound Mordhau Terrain Hit Dirt", "0CompliSoundEmporium.rte");
	self.HitSFX.Sand = CreateSoundContainer("CompliSound Mordhau Terrain Hit Sand", "0CompliSoundEmporium.rte");
	self.HitSFX.SolidMetal = CreateSoundContainer("CompliSound Mordhau Terrain Hit SolidMetal", "0CompliSoundEmporium.rte");
	self.HitSFX.BeingBlocked = CreateSoundContainer("Being Blocked Valiance Flail", "Valiance.rte");
	self.HitSFX.ChainAdd = CreateSoundContainer("Chain Blunt Add Valiance", "Valiance.rte");
	self.HitSFX.PlateAdd = CreateSoundContainer("Plate Blunt Add Valiance", "Valiance.rte");
	
	-- Same as HitMOFXFunction. Happens on the OnMessage received when querying for being blocked, by default just handles playing BeingBlocked.
	-- Signature = (self)
	self.BeingBlockedFXFunction = nil;
	
	-- Same as HitMOFXFunction. Happens when blocking an attack, handles Stab/Slash, Heavy, and ParryAdd.
	-- Signature: (self, string attackType, absoluteHitPos)
	self.BlockFXFunction = nil;
	
	self.BlockGFX = {};
	self.BlockGFX.BlockSlash = CreateMOSRotating("CompliSound Mordhau Block Slash Effect", "0CompliSoundEmporium.rte");
	self.BlockGFX.BlockStab = CreateMOSRotating("CompliSound Mordhau Block Stab Effect", "0CompliSoundEmporium.rte");
	self.BlockGFX.ParryAdd = CreateMOSRotating("CompliSound Mordhau Parry Effect", "0CompliSoundEmporium.rte");
	self.BlockGFX.HeavyBlockAdd = CreateMOSRotating("CompliSound Mordhau Heavy Block Effect", "0CompliSoundEmporium.rte");
	
	self.BlockSFX = {};
	self.BlockSFX.BlockSlash = CreateSoundContainer("Block Slash Valiance Flail", "Valiance.rte");
	self.BlockSFX.BlockStab = CreateSoundContainer("Block Stab Valiance Flail", "Valiance.rte");
	self.BlockSFX.ParryAdd = CreateSoundContainer("Parry Add Valiance Flail", "Valiance.rte");
	self.BlockSFX.HeavyBlockAdd = CreateSoundContainer("Heavy Block Add Valiance Flail", "Valiance.rte");
	
	-- Sound for being disarmed if it's enabled. Follows the weapon.
	self.DisarmSound = CreateSoundContainer("Disarm Valiance Warhammer");

	-----------------
	----------------- PhaseSets
	-----------------	
	
	-- PhaseSet to trigger when block is inputted (reload button)
	-- A sane block should include a short parriesAttacks phase and a canBeHeld phase that blocksAttacks, but this is not required. You can do whatever
	-- you like, including making a block that only parries for a short period of time before returning.
	self.BlockInputPhaseSetName = "Block PhaseSet";
	
	-- PhaseSet to trigger when regular weapon fire is inputted
	self.PrimaryInputPhaseSetName = "Slash PhaseSet";
	-- PhaseSet to trigger when primary hotkey is inputted
	self.PrimaryHotkeyInputPhaseSetName = "Overhead PhaseSet";
	-- PhaseSet to trigger when auxiliary hotkey is inputted
	self.AuxiliaryHotkeyInputPhaseSetName = "Stab PhaseSet";
	
	-- A table of PhaseSet names that the AI can randomly choose to attack with.
	self.ValidAIAttackPhaseSets = {"Slash PhaseSet",
								   "Stab PhaseSet",
								   "Overhead PhaseSet",
	};
	
	-- PhaseSet that triggers when parried - should look like being deflected.
	-- This is a regular PhaseSet, so unless you want this weapon greatly nullified when parried,
	-- you should make sure the phases in it canBeBlockCancelled.
	self.ParriedReactionPhaseSetName = "Parried Reaction PhaseSet";
	
	-- PhaseSet to trigger when an actor equips this from inventory.
	-- Doesn't trigger when being picked up from the ground.
	self.EquipPhaseSetName = "Equip PhaseSet";
	
	-----------------
	----------------- PhaseSet definitions
	-----------------	

	-- A "PhaseSet" is a full animation that plays out. It can do a lot of things - attack, be blocked, block attacks, etc.
	self.PhaseSets = {};
	
	------------------------------------------------------------------------------
	---------------------------------PHASESET-------------------------------------
	------------------------------------------------------------------------------
	
	local phaseSetIndex = 1;
	local phaseSet = {};
	
	phaseSet.Name = "Slash PhaseSet";
	phaseSet.canBeCombodInto = true;
	phaseSet.sameInputComboPhaseSet = "Stab PhaseSet";
	phaseSet.isBlockingPhaseSet = false;
	phaseSet.isAttackingPhaseSet = true;
	phaseSet.HFlipSwitchLimit = 3;
	phaseSet.AIRange = 44;
	phaseSet.Phases = {};
	
	self.PhaseSets[phaseSetIndex] = phaseSet;
	
	----------------------------------PHASE---------------------------------------
	
	local phaseIndex = 1;
	local Phase = {};
	
	Phase.Name = "Slash Prepare";
	Phase.Duration = 280;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = false;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 5;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 0.6;
	Phase.angleStart = 0;
	Phase.angleEnd = -45;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(0, 0);
	Phase.stanceOffsetEnd = Vector(4, 10);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Slash Flick";
	Phase.Duration = 250;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = false;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 5;
	Phase.frameEnd = 1;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -45;
	Phase.angleEnd = 70;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(0, 10);
	Phase.stanceOffsetEnd = Vector(-10, -10);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Chain Movement Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Slash Late Prepare";
	Phase.Duration = 110;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = true;
	Phase.doesDamage = false;
	Phase.attackType = "Slash";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 1.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(-1, 6);
	Phase.rayVecSecondPos = Vector(1, 6);
	Phase.rayDensity = 3;
	Phase.rayRange = 26;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 90;
	
	Phase.frameStart = 2;
	Phase.frameEnd = 6;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = 70;
	Phase.angleEnd = -50;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(-6, -10);
	Phase.stanceOffsetEnd = Vector(7, -10);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Whoosh Slash Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Slash Early Attack";
	Phase.Duration = 30;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = true;
	Phase.doesDamage = false;
	Phase.attackType = "Slash";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 1.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(-1, 6);
	Phase.rayVecSecondPos = Vector(1, 6);
	Phase.rayDensity = 3;
	Phase.rayRange = 26;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 90;
	
	Phase.frameStart = 6;
	Phase.frameEnd = 6;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -50;
	Phase.angleEnd = -90;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(7, -10);
	Phase.stanceOffsetEnd = Vector(7, -2);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Slash Attack";
	Phase.Duration = 150;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = true;
	Phase.doesDamage = true;
	Phase.attackType = "Slash";
	Phase.Cleaves = true;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 130;
	Phase.Damage = 3.0;
	Phase.woundDamageMultiplier = 2.2;
	Phase.woundBleedMultiplier = 1.0;
	Phase.staminaDamageMultiplier = 1.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(-1, 6);
	Phase.rayVecSecondPos = Vector(1, 6);
	Phase.rayDensity = 3;
	Phase.rayRange = 26;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 90;
	
	Phase.frameStart = 6;
	Phase.frameEnd = 11;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -90;
	Phase.angleEnd = -100;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(7, -2);
	Phase.stanceOffsetEnd = Vector(15, -4);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Slash Rebound";
	Phase.Duration = 120;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = true;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 11;
	Phase.frameEnd = 16;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -90;
	Phase.angleEnd = -80;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(15, -4);
	Phase.stanceOffsetEnd = Vector(10, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Chain Movement Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Slash Late Rebound";
	Phase.Duration = 220;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = true;
	Phase.isAfterFinalAttackPhase = true;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 1;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 0.6;
	Phase.angleStart = -80;
	Phase.angleEnd = -25;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(10, 0);
	Phase.stanceOffsetEnd = Vector(-2, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Slash Recover";
	Phase.Duration = 300;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = true;
	Phase.isAfterFinalAttackPhase = true;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 0.4;
	Phase.angleStart = -25;
	Phase.angleEnd = -15;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(-2, 0);
	Phase.stanceOffsetEnd = Vector(0, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	------------------------------------------------------------------------------
	---------------------------------PHASESET-------------------------------------
	------------------------------------------------------------------------------
	-- The Flail doesn't stab: this input is a low swing, for legs and for getting under a raised weapon.
	
	local phaseSetIndex = phaseSetIndex + 1;
	local phaseSet = {};
	
	phaseSet.Name = "Stab PhaseSet";
	phaseSet.canBeCombodInto = true;
	phaseSet.sameInputComboPhaseSet = "Slash PhaseSet";
	phaseSet.isBlockingPhaseSet = false;
	phaseSet.isAttackingPhaseSet = true;
	phaseSet.HFlipSwitchLimit = 3;
	phaseSet.AIRange = 44;
	phaseSet.Phases = {};
	
	self.PhaseSets[phaseSetIndex] = phaseSet;
	
	----------------------------------PHASE---------------------------------------
	
	local phaseIndex = 1;
	local Phase = {};
	
	Phase.Name = "Low Swing Prepare";
	Phase.Duration = 280;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = false;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 5;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 0.6;
	Phase.angleStart = 0;
	Phase.angleEnd = -45;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(0, 0);
	Phase.stanceOffsetEnd = Vector(4, -10);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Low Swing Flick";
	Phase.Duration = 250;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = false;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 5;
	Phase.frameEnd = 1;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -45;
	Phase.angleEnd = 70;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(0, -10);
	Phase.stanceOffsetEnd = Vector(-10, 10);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Chain Movement Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Low Swing Late Prepare";
	Phase.Duration = 110;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = true;
	Phase.doesDamage = false;
	Phase.attackType = "Slash";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 1.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(-1, 6);
	Phase.rayVecSecondPos = Vector(1, 6);
	Phase.rayDensity = 3;
	Phase.rayRange = 26;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 90;
	
	Phase.frameStart = 2;
	Phase.frameEnd = 6;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = 70;
	Phase.angleEnd = -50;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(-6, 6);
	Phase.stanceOffsetEnd = Vector(7, 6);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Whoosh Slash Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Low Swing Early Attack";
	Phase.Duration = 30;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = true;
	Phase.doesDamage = false;
	Phase.attackType = "Slash";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 1.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(-1, 6);
	Phase.rayVecSecondPos = Vector(1, 6);
	Phase.rayDensity = 3;
	Phase.rayRange = 26;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 90;
	
	Phase.frameStart = 6;
	Phase.frameEnd = 6;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -50;
	Phase.angleEnd = -90;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(7, 6);
	Phase.stanceOffsetEnd = Vector(7, 2);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Low Swing Attack";
	Phase.Duration = 150;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = true;
	Phase.doesDamage = true;
	Phase.attackType = "Slash";
	Phase.Cleaves = true;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 130;
	Phase.Damage = 3.0;
	Phase.woundDamageMultiplier = 2.2;
	Phase.woundBleedMultiplier = 1.0;
	Phase.staminaDamageMultiplier = 1.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(-1, 6);
	Phase.rayVecSecondPos = Vector(1, 6);
	Phase.rayDensity = 3;
	Phase.rayRange = 26;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 90;
	
	Phase.frameStart = 6;
	Phase.frameEnd = 11;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -90;
	Phase.angleEnd = -100;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(7, 2);
	Phase.stanceOffsetEnd = Vector(15, -4);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Low Swing Rebound";
	Phase.Duration = 120;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = true;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 11;
	Phase.frameEnd = 16;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -90;
	Phase.angleEnd = -80;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(15, -4);
	Phase.stanceOffsetEnd = Vector(10, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Chain Movement Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Low Swing Late Rebound";
	Phase.Duration = 220;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = true;
	Phase.isAfterFinalAttackPhase = true;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 1;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 0.6;
	Phase.angleStart = -80;
	Phase.angleEnd = -25;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(10, 0);
	Phase.stanceOffsetEnd = Vector(-2, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Low Swing Recover";
	Phase.Duration = 300;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = true;
	Phase.isAfterFinalAttackPhase = true;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 0.4;
	Phase.angleStart = -25;
	Phase.angleEnd = -15;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(-2, 0);
	Phase.stanceOffsetEnd = Vector(0, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	------------------------------------------------------------------------------
	---------------------------------PHASESET-------------------------------------
	------------------------------------------------------------------------------
	
	local phaseSetIndex = phaseSetIndex + 1;
	local phaseSet = {};
	
	phaseSet.Name = "Overhead PhaseSet";
	phaseSet.canBeCombodInto = true;
	phaseSet.sameInputComboPhaseSet = "Overhead PhaseSet";
	phaseSet.isBlockingPhaseSet = false;
	phaseSet.isAttackingPhaseSet = true;
	phaseSet.HFlipSwitchLimit = 3;
	phaseSet.AIRange = 42;
	phaseSet.Phases = {};
	
	self.PhaseSets[phaseSetIndex] = phaseSet;
	
	----------------------------------PHASE---------------------------------------
	
	local phaseIndex = 1;
	local Phase = {};
	
	Phase.Name = "Overhead Prepare";
	Phase.Duration = 300;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = false;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 5;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 0.6;
	Phase.angleStart = -15;
	Phase.angleEnd = 90;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(0, 0);
	Phase.stanceOffsetEnd = Vector(-5, -4);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Overhead Flick";
	Phase.Duration = 300;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = false;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 6;
	Phase.frameEnd = 1;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = 90;
	Phase.angleEnd = 0;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(-5, -13);
	Phase.stanceOffsetEnd = Vector(-4, -13);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Chain Movement Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Overhead Late Prepare";
	Phase.Duration = 50;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = true;
	Phase.doesDamage = false;
	Phase.attackType = "Slash";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 1.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(-1, 6);
	Phase.rayVecSecondPos = Vector(1, 6);
	Phase.rayDensity = 3;
	Phase.rayRange = 26;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 90;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 1;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = 0;
	Phase.angleEnd = 20;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(-4, -13);
	Phase.stanceOffsetEnd = Vector(6, -10);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Whoosh Slash Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Overhead Attack";
	Phase.Duration = 220;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = true;
	Phase.doesDamage = true;
	Phase.attackType = "Slash";
	Phase.Cleaves = true;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 170;
	Phase.Damage = 5.0;
	Phase.woundDamageMultiplier = 1.8;
	Phase.woundBleedMultiplier = 1.0;
	Phase.staminaDamageMultiplier = 1.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(-1, 6);
	Phase.rayVecSecondPos = Vector(1, 6);
	Phase.rayDensity = 3;
	Phase.rayRange = 26;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 90;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 1;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = 20;
	Phase.angleEnd = -130;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(6, -10);
	Phase.stanceOffsetEnd = Vector(15, 15);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Overhead Rebound";
	Phase.Duration = 120;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = true;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 1;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -120;
	Phase.angleEnd = -130;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(15, 15);
	Phase.stanceOffsetEnd = Vector(10, 15);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Chain Movement Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Overhead Recover";
	Phase.Duration = 450;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = true;
	Phase.isAfterFinalAttackPhase = true;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0.5;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 1;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseLinear;
	
	Phase.rotationSpeed = 0.4;
	Phase.angleStart = -120;
	Phase.angleEnd = -15;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;
	Phase.stanceOffsetStart = Vector(10, 15);
	Phase.stanceOffsetEnd = Vector(0, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = true;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	------------------------------------------------------------------------------
	---------------------------------PHASESET-------------------------------------
	------------------------------------------------------------------------------
	
	local phaseSetIndex = phaseSetIndex + 1;
	local phaseSet = {};
	
	phaseSet.Name = "Block PhaseSet";
	phaseSet.canBeCombodInto = true;
	phaseSet.sameInputComboPhaseSet = nil;
	phaseSet.isBlockingPhaseSet = true;
	phaseSet.isAttackingPhaseSet = false;
	phaseSet.HFlipSwitchLimit = -1;
	phaseSet.AIRange = -1;
	phaseSet.Phases = {};
	
	self.PhaseSets[phaseSetIndex] = phaseSet;
	
	----------------------------------PHASE---------------------------------------
	
	local phaseIndex = 1;
	local Phase = {};
	
	Phase.Name = "Block Parry";
	Phase.Duration = 125;
	
	Phase.parriesAttacks = true;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = false;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;

	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 0;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseInOutCubic;
	
	Phase.rotationSpeed = 1.0;
	Phase.angleStart = -15;
	Phase.angleEnd = -130;
	Phase.angleEasingFunc = self.EaseInOutCubic;
	
	Phase.stanceOffsetSpeed = 1;	
	Phase.stanceOffsetStart = Vector(-4, -15);
	Phase.stanceOffsetEnd = Vector(-4, -25);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = false;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Block Hold";
	Phase.Duration = 150;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = true;
	Phase.canBeHeld = true;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = true;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 0;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseInOutCubic;
	
	Phase.rotationSpeed = 0.6;	
	Phase.angleStart = -130;
	Phase.angleEnd = -140;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;	
	Phase.stanceOffsetStart = Vector(-4, -20);
	Phase.stanceOffsetEnd = Vector(-4, -20);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = false;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Block Return 1";
	Phase.Duration = 150;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = false;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = true;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 0;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseInOutCubic;
	
	Phase.rotationSpeed = 0.2;	
	Phase.angleStart = -140;
	Phase.angleEnd = -50;
	Phase.angleEasingFunc = self.EaseInOutCubic;
	
	Phase.stanceOffsetSpeed = 0.75;	
	Phase.stanceOffsetStart = Vector(-4, -20);
	Phase.stanceOffsetEnd = Vector(0, -10);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = false;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	phaseIndex = phaseIndex + 1;
	Phase = {};
	
	Phase.Name = "Block Return 2";
	Phase.Duration = 150;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;
	
	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 0;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseInOutCubic;
	
	Phase.rotationSpeed = 0.2;	
	Phase.angleStart = -50;
	Phase.angleEnd = -15;
	Phase.angleEasingFunc = self.EaseInOutCubic;
	
	Phase.stanceOffsetSpeed = 0.75;	
	Phase.stanceOffsetStart = Vector(0, -10);
	Phase.stanceOffsetEnd = Vector(0, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = false;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	------------------------------------------------------------------------------
	---------------------------------PHASESET-------------------------------------
	------------------------------------------------------------------------------
	
	local phaseSetIndex = phaseSetIndex + 1;
	local phaseSet = {};
	
	phaseSet.Name = "Parried Reaction PhaseSet";
	phaseSet.canBeCombodInto = true;
	phaseSet.sameInputComboPhaseSet = nil;
	phaseSet.isBlockingPhaseSet = false;
	phaseSet.isAttackingPhaseSet = false;
	phaseSet.HFlipSwitchLimit = -1;
	phaseSet.AIRange = -1;
	phaseSet.Phases = {};
	
	self.PhaseSets[phaseSetIndex] = phaseSet;
	
	----------------------------------PHASE---------------------------------------
	
	local phaseIndex = 1;
	local Phase = {};
	
	Phase.Name = "Reaction";
	Phase.Duration = 200;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = false;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;

	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 0;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseInOutCubic;
	
	Phase.rotationSpeed = 0.6;
	Phase.angleStart = 90;
	Phase.angleEnd = 80;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;	
	Phase.stanceOffsetStart = Vector(0, 0);
	Phase.stanceOffsetEnd = Vector(-6, -20);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = false;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	local phaseIndex = phaseIndex + 1;
	local Phase = {};
	
	Phase.Name = "Reaction Recover";
	Phase.Duration = 300;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = false;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;

	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 0;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseInOutCubic;
	
	Phase.rotationSpeed = 0.4;
	Phase.angleStart = 80;
	Phase.angleEnd = -15;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;	
	Phase.stanceOffsetStart = Vector(-6, -20);
	Phase.stanceOffsetEnd = Vector(-0, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = false;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	------------------------------------------------------------------------------
	---------------------------------PHASESET-------------------------------------
	------------------------------------------------------------------------------
	
	local phaseSetIndex = phaseSetIndex + 1;
	local phaseSet = {};
	
	phaseSet.Name = "Equip PhaseSet";
	phaseSet.canBeCombodInto = false;
	phaseSet.sameInputComboPhaseSet = nil;
	phaseSet.isBlockingPhaseSet = false;
	phaseSet.isAttackingPhaseSet = false;
	phaseSet.HFlipSwitchLimit = -1;
	phaseSet.AIRange = -1;
	phaseSet.Phases = {};
	
	self.PhaseSets[phaseSetIndex] = phaseSet;
	
	----------------------------------PHASE---------------------------------------
	
	local phaseIndex = 1;
	local Phase = {};
	
	Phase.Name = "Equip Unholster";
	Phase.Duration = 200;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = false;
	Phase.isAfterFinalAttackPhase = false;

	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 6;
	Phase.frameEnd = 4;
	Phase.frameEasingFunc = self.EaseInOutCubic;
	
	Phase.rotationSpeed = 0.6;
	Phase.angleStart = -250;
	Phase.angleEnd = -220;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;	
	Phase.stanceOffsetStart = Vector(-3, 15);
	Phase.stanceOffsetEnd = Vector(10, -20);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = CreateSoundContainer("Equip Valiance Flail", "Valiance.rte");
	Phase.soundStartStopsOnHit = false;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;
	
	----------------------------------PHASE---------------------------------------
	
	local phaseIndex = phaseIndex + 1;
	local Phase = {};
	
	Phase.Name = "Equip Upright";
	Phase.Duration = 200;
	
	Phase.parriesAttacks = false;
	Phase.blocksAttacks = false;
	Phase.canBeHeld = false;
	Phase.canBeBlockCancelled = true;
	Phase.allowsPhaseSetBuffering = true;
	Phase.canComboOut = true;
	Phase.isAfterFinalAttackPhase = false;

	Phase.canBeBlocked = false;
	Phase.doesDamage = false;
	Phase.attackType = "None";
	Phase.Cleaves = false;
	Phase.isInterruptableByTerrain = false;
	Phase.kineticEnergy = 0;
	Phase.Damage = 0.0;
	Phase.woundDamageMultiplier = 0.0;
	Phase.woundBleedMultiplier = 0.0;
	Phase.staminaDamageMultiplier = 0.0;
	Phase.dismemberInsteadOfGibbing = false;
	Phase.rayVecFirstPos = Vector(0, 0);
	Phase.rayVecSecondPos = Vector(0, 0);
	Phase.rayDensity = 0;
	Phase.rayRange = 0;
	Phase.rayTerrainRangeMultiplier = 0;
	Phase.rayAngle = 0;
	
	Phase.frameStart = 4;
	Phase.frameEnd = 0;
	Phase.frameEasingFunc = self.EaseInOutCubic;
	
	Phase.rotationSpeed = 0.6;
	Phase.angleStart = -220;
	Phase.angleEnd = -15;
	Phase.angleEasingFunc = self.EaseLinear;
	
	Phase.stanceOffsetSpeed = 1;	
	Phase.stanceOffsetStart = Vector(10, -20);
	Phase.stanceOffsetEnd = Vector(0, 0);
	Phase.stanceEasingFunc = self.EaseLinear;
	
	Phase.jointOffsetSpeed = 1;
	Phase.jointOffset = Vector(0, 10.5);
	Phase.supportOffsetSpeed = 1;
	Phase.supportOffset = Vector(0, 10.5);
	
	Phase.soundStart = nil;
	Phase.soundStartStopsOnHit = false;
	Phase.soundEnd = nil;
	
	Phase.enterPhaseCallback = function (self)
		
	end
	Phase.constantCallback = function (self)
		
	end
	Phase.exitPhaseCallback = function (self)
		
	end
	
	self.PhaseSets[phaseSetIndex].Phases[phaseIndex] = Phase;

end