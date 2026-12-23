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
	
	-- One of two voices
	local voice = math.random() < 0.5 and "" or " DemiGod";

	self.ValianceAHumanVOSounds = {};
	self.ValianceAHumanVOSounds.Warcry = CreateSoundContainer("VO Warcry Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.PainSpoken = CreateSoundContainer("VO Pain Spoken Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.PainLight = CreateSoundContainer("VO Pain Light Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.PainMedium = CreateSoundContainer("VO Pain Medium Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.PainSerious = CreateSoundContainer("VO Pain Serious Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackLight = CreateSoundContainer("VO Attack Light Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackMedium = CreateSoundContainer("VO Attack Medium Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackLarge = CreateSoundContainer("VO Attack Large Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.AttackExtreme = CreateSoundContainer("VO Attack Extreme Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Battlecry = CreateSoundContainer("VO Battlecry Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.BlockLight = CreateSoundContainer("VO Block Light Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.BlockMedium = CreateSoundContainer("VO Block Medium Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.DeathEpic = CreateSoundContainer("VO Death Epic Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.CannotReload = CreateSoundContainer("VO Cannot Reload Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Disarmed = CreateSoundContainer("VO Disarmed Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Gasp = CreateSoundContainer("VO Gasp Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.LostArm = CreateSoundContainer("VO Lost Arm Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.LostLeg = CreateSoundContainer("VO Lost Leg Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.NoStaminaLoop = CreateSoundContainer("VO No Stamina Loop Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.StaminaDeplete = CreateSoundContainer("VO Stamina Deplete Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.StaminaRecover = CreateSoundContainer("VO Stamina Recover Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Rage = CreateSoundContainer("VO Rage Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Scream = CreateSoundContainer("VO Scream Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Taunt = CreateSoundContainer("VO Taunt Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Unphased = CreateSoundContainer("VO Unphased Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Spot = CreateSoundContainer("VO Spot Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Archers = CreateSoundContainer("VO Archers Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Losing = CreateSoundContainer("VO Losing Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.Victory = CreateSoundContainer("VO Victory Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseMount = CreateSoundContainer("VO Horse Mount Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseInitiate = CreateSoundContainer("VO Horse Initiate Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseDecelerate = CreateSoundContainer("VO Horse Decelerate Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseControl = CreateSoundContainer("VO Horse Control Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseSoothe = CreateSoundContainer("VO Horse Soothe Valiance Crusader" .. voice, "Valiance.rte");
	self.ValianceAHumanVOSounds.HorseDeath = CreateSoundContainer("VO Horse Death Valiance Crusader" .. voice, "Valiance.rte");

end