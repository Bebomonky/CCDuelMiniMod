function Create(self)
	self.ValianceAHumanJumpStrength = 8.0;

	self.ValianceAHumanAccelerationFactor = 0.8;
	self.ValianceAHumanDecelerationFactor = 1.0;
	self.ValianceAHumanWalkMultiplier = 1.0;
	self.ValianceAHumanSprintMultiplier = 2.0;
	self.ValianceAHumanSprintingRotAngleOffset = -0.15;
	self.ValianceAHumanCrouchRunAmount = 1.0;
	
	-- How well the computer fights in melee, from 0 to 1. The game's AI skill for the team lowers it by up to half.
	-- An enemy's Skill in a level replaces this.
	self.MeleeAISkill = 0.3;

	self.CompliSoundActorTerrainSoundDefaultVolumeOverride = 1.0;
	self.CompliSoundActorTerrainSoundPitchOverride = 1.05;

	self.ValianceAHumanFoleySounds = {};
	self.ValianceAHumanFoleySounds.Walk = CreateSoundContainer("Walk Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Sprint = CreateSoundContainer("Sprint Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Jump = CreateSoundContainer("Foley Short Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Land = CreateSoundContainer("Foley Long Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Crouch = CreateSoundContainer("Crouch Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Stand = CreateSoundContainer("Stand Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.ProneStart = CreateSoundContainer("Foley Long Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Prone = CreateSoundContainer("Foley Short Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Crawl = CreateSoundContainer("Foley Long Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Attack = CreateSoundContainer("Foley Short Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.AttackWindup = CreateSoundContainer("Foley Long Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanFoleySounds.ImpactLight = nil;
	self.ValianceAHumanFoleySounds.ImpactHeavy = nil;

	self.ValianceAHumanVOSounds = {};
	self.ValianceAHumanVOSounds.Warcry = CreateSoundContainer("VO Warcry Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainSpoken = CreateSoundContainer("VO Pain Spoken Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainLight = CreateSoundContainer("VO Pain Light Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainMedium = CreateSoundContainer("VO Pain Medium Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainSerious = CreateSoundContainer("VO Pain Serious Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackLight = CreateSoundContainer("VO Attack Light Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackMedium = CreateSoundContainer("VO Attack Medium Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackLarge = CreateSoundContainer("VO Attack Large Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackExtreme = CreateSoundContainer("VO Attack Extreme Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.BlockLight = CreateSoundContainer("VO Block Light Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.BlockMedium = CreateSoundContainer("VO Block Medium Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.Disarmed = CreateSoundContainer("VO Disarmed Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.LostArm = CreateSoundContainer("VO Lost Arm Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.LostLeg = CreateSoundContainer("VO Lost Leg Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.NoStaminaLoop = CreateSoundContainer("VO No Stamina Loop Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.StaminaDeplete = CreateSoundContainer("VO Stamina Deplete Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.StaminaRecover = CreateSoundContainer("VO Stamina Recover Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.Rage = CreateSoundContainer("VO Rage Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.Spot = CreateSoundContainer("VO Spot Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.Archers = CreateSoundContainer("VO Archers Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.Losing = CreateSoundContainer("VO Losing Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.Victory = CreateSoundContainer("VO Victory Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseMount = CreateSoundContainer("VO Horse Mount Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseInitiate = CreateSoundContainer("VO Horse Initiate Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseDecelerate = CreateSoundContainer("VO Horse Decelerate Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseControl = CreateSoundContainer("VO Horse Control Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseSoothe = CreateSoundContainer("VO Horse Soothe Valiance Musketeer", "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseDeath = CreateSoundContainer("VO Horse Death Valiance Musketeer", "Valiance.rte");

end