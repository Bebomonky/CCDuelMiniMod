function Create(self)
	self.ValianceAHumanJumpStrength = 7.0;
	-- Kicking at full sprint runs people over
	self.ValianceCanCharge = true;
	
	self.ValianceAHumanAccelerationFactor = 0.6;
	self.ValianceAHumanDecelerationFactor = 1.0;
	self.ValianceAHumanWalkMultiplier = 1.0;
	self.ValianceAHumanSprintMultiplier = 2.0;
	self.ValianceAHumanSprintingRotAngleOffset = -0.15;
	self.ValianceAHumanCrouchRunAmount = 1.0;
	
	-- How well the computer fights in melee, from 0 to 1. The game's AI skill for the team lowers it by up to half.
	-- An enemy's Skill in a level replaces this.
	self.MeleeAISkill = 0.9;
	
	self.CompliSoundActorTerrainSoundDefaultVolumeOverride = 1.0;
	self.CompliSoundActorTerrainSoundPitchOverride = 1.0;

	self.ValianceAHumanFoleySounds = {};
	self.ValianceAHumanFoleySounds.Walk = CreateSoundContainer("Walk Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Sprint = CreateSoundContainer("Sprint Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Jump = CreateSoundContainer("Foley Short Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Land = CreateSoundContainer("Foley Long Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Crouch = CreateSoundContainer("Crouch Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Stand = CreateSoundContainer("Stand Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.ProneStart = CreateSoundContainer("Foley Long Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Prone = CreateSoundContainer("Foley Short Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Crawl = CreateSoundContainer("Foley Long Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.Attack = CreateSoundContainer("Foley Short Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.AttackWindup = CreateSoundContainer("Foley Long Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanFoleySounds.ImpactLight = nil;
	self.ValianceAHumanFoleySounds.ImpactHeavy = nil;
	
	self.ValianceAHumanVOSounds = {};
	self.ValianceAHumanVOSounds.Warcry = CreateSoundContainer("VO Warcry Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainSpoken = CreateSoundContainer("VO Pain Spoken Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainLight = CreateSoundContainer("VO Pain Light Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainMedium = CreateSoundContainer("VO Pain Medium Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.PainSerious = CreateSoundContainer("VO Pain Serious Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackLight = CreateSoundContainer("VO Attack Light Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackMedium = CreateSoundContainer("VO Attack Medium Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackLarge = CreateSoundContainer("VO Attack Large Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackExtreme = CreateSoundContainer("VO Attack Extreme Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.Battlecry = CreateSoundContainer("VO Battlecry Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.BlockLight = CreateSoundContainer("VO Block Light Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.BlockMedium = CreateSoundContainer("VO Block Medium Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.DeathEpic = CreateSoundContainer("VO Death Epic Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.CannotReload = CreateSoundContainer("VO Cannot Reload Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.Disarmed = CreateSoundContainer("VO Disarmed Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.Gasp = CreateSoundContainer("VO Gasp Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.LostArm = CreateSoundContainer("VO Lost Arm Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.LostLeg = CreateSoundContainer("VO Lost Leg Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.NoStaminaLoop = CreateSoundContainer("VO No Stamina Loop Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.StaminaDeplete = CreateSoundContainer("VO Stamina Deplete Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.StaminaRecover = CreateSoundContainer("VO Stamina Recover Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.Rage = CreateSoundContainer("VO Rage Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.Scream = CreateSoundContainer("VO Scream Valiance Crusader", "Valiance.rte");
	self.ValianceAHumanVOSounds.Taunt = CreateSoundContainer("VO Taunt Valiance Crusader", "Valiance.rte");

end