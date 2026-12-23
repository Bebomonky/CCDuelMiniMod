function Create(self)
	self.ValianceAHumanJumpStrength = 6.0;
	-- Kicking at full sprint runs people over
	self.ValianceCanCharge = true;

	self.ValianceAHumanAccelerationFactor = 0.3;
	self.ValianceAHumanDecelerationFactor = 1.0;
	self.ValianceAHumanWalkMultiplier = 1.0;
	self.ValianceAHumanSprintMultiplier = 2.0;
	self.ValianceAHumanSprintingRotAngleOffset = -0.15;
	self.ValianceAHumanCrouchRunAmount = 1.0;

	-- How well the computer fights in melee, from 0 to 1. The game's AI skill for the team lowers it by up to half.
	-- An enemy's Skill in a level replaces this.
	self.MeleeAISkill = 1.0;

	self.CompliSoundActorTerrainSoundDefaultVolumeOverride = 1.0;
	self.CompliSoundActorTerrainSoundPitchOverride = 0.8;

	self.ValianceAHumanFoleySounds = {};
	self.ValianceAHumanFoleySounds.Walk = CreateSoundContainer("Walk Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Sprint = CreateSoundContainer("Sprint Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Jump = CreateSoundContainer("Foley Short Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Land = CreateSoundContainer("Foley Long Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Crouch = CreateSoundContainer("Crouch Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Stand = CreateSoundContainer("Stand Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.ProneStart = CreateSoundContainer("Foley Long Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Prone = CreateSoundContainer("Foley Short Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Crawl = CreateSoundContainer("Foley Long Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Attack = CreateSoundContainer("Foley Short Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.AttackWindup = CreateSoundContainer("Foley Long Valiance Commander", "Valiance.rte");
	self.ValianceAHumanFoleySounds.ImpactLight = nil;
	self.ValianceAHumanFoleySounds.ImpactHeavy = nil;

	self.ValianceAHumanVOSounds = {};
	self.ValianceAHumanVOSounds.Warcry = CreateSoundContainer("VO Warcry Valiance Commander", "Valiance.rte");
	-- Shouted instead of a warcry every now and then
	self.ValianceAHumanVOSounds.Hold = CreateSoundContainer("VO Hold Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainSpoken = CreateSoundContainer("VO Pain Spoken Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainLight = CreateSoundContainer("VO Pain Light Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainMedium = CreateSoundContainer("VO Pain Medium Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainSerious = CreateSoundContainer("VO Pain Serious Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackLight = CreateSoundContainer("VO Attack Light Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackMedium = CreateSoundContainer("VO Attack Medium Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackLarge = CreateSoundContainer("VO Attack Large Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackExtreme = CreateSoundContainer("VO Attack Extreme Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.BlockLight = CreateSoundContainer("VO Block Light Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.BlockMedium = CreateSoundContainer("VO Block Medium Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.Disarmed = CreateSoundContainer("VO Disarmed Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.LostArm = CreateSoundContainer("VO Lost Arm Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.LostLeg = CreateSoundContainer("VO Lost Leg Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.NoStaminaLoop = CreateSoundContainer("VO No Stamina Loop Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.StaminaDeplete = CreateSoundContainer("VO Stamina Deplete Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.StaminaRecover = CreateSoundContainer("VO Stamina Recover Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.Death = CreateSoundContainer("VO Death Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.Rage = CreateSoundContainer("VO Rage Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.Spot = CreateSoundContainer("VO Spot Valiance Commander", "Valiance.rte");
	self.ValianceAHumanVOSounds.Archers = CreateSoundContainer("VO Archers Valiance Commander", "Valiance.rte");

end