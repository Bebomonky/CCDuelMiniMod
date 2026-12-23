-- Settings for the ballista's bolt. Everything else is in Devices/Weapons/Ranged/Shared/Arrow.lua.
function Create(self)
	-- Wounds dealt by a hit, and their damage: 1.1 + WoundMultiplier * speed / WoundMultiplierSpeed
	self.ArrowWounds = 30;
	self.WoundMultiplier = 2.5;
	self.WoundMultiplierSpeed = 120;
	-- Wounds dealt to a weapon that blocks this
	self.WeaponWounds = 30;
	
	-- Goes through this many targets, each time at 60% of the speed, and sticks in the next one.
	-- Shields and weapons that block it save whoever holds them, but don't stop it either
	self.Pierces = 3;
	self.Unstoppable = true;
	-- Takes off heads and limbs whole
	self.Dismembers = true;
	
	-- Keep the speed in Aim.lua the same as this, so that the computer aims right
	self.LaunchSpeed = 120;
	
	self.Whistles = false;
	self.FlyPitch = RangeRand(0.05, 0.15);
	self.FlyPitchSpeed = 35;
	self.FlyVolumeSpeed = 50;
	-- Whose sounds it makes, instead of an arrow's
	self.SoundNames = "Ballista Bolt";
end
