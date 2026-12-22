-- Settings for this arrow. Everything else is in Ranged/Shared/Arrow.lua.
function Create(self)
	-- Wounds dealt by a hit, and their damage: 1.1 + WoundMultiplier * speed / WoundMultiplierSpeed
	self.ArrowWounds = 9;
	self.WoundMultiplier = 2.0;
	self.WoundMultiplierSpeed = 140;
	-- Wounds dealt to a weapon that blocks this. A parry shrugs them off.
	self.WeaponWounds = 9;
	
	-- Goes through the first target and into the next one, at 60% speed
	self.Pierces = true;
	-- Takes off heads and limbs whole
	self.Dismembers = true;
	
	-- Keep AIFireVel in the ini the same as this, so that the AI aims right
	self.LaunchSpeed = 120;
	
	self.Whistles = false;
	self.FlyPitch = RangeRand(0.05, 0.15);
	self.FlyPitchSpeed = 35;
	self.FlyVolumeSpeed = 50;
end
