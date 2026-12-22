-- Settings for this arrow. Everything else is in Ranged/Shared/Arrow.lua.
function Create(self)
	-- Wounds dealt by a hit, and their damage: 1.1 + WoundMultiplier * speed / WoundMultiplierSpeed
	self.ArrowWounds = 3;
	self.WoundMultiplier = 1.7;
	self.WoundMultiplierSpeed = 60;
	-- Wounds dealt to a weapon that blocks this. A parry shrugs them off.
	self.WeaponWounds = 3;
	
	-- Goes through the first target and into the next one, at 60% speed
	self.Pierces = false;
	-- Takes off heads and limbs whole
	self.Dismembers = false;
	
	self.Whistles = true;
	self.FlyPitch = RangeRand(1.1, 1.2);
	self.FlyPitchSpeed = 20;
	self.FlyVolumeSpeed = 80;
end
