-- See WoodKiteMordhauStats.lua for what all of these do.
-- Sounds and dents come from Shields/Shared/Shield.lua, since they depend on what the shield is made of.
function Create(self)
	self.ShieldName = "ParryingShield";
	-- Pitch of the drop and equip sounds
	self.SoundPitch = 1.4;
	
	self.BlockingAnimation = true;
	self.BlockingStanceOffset = Vector(8, -8);
	self.IdleRotationTarget = 5;
	self.BlockingRotationTarget = 25;
	self.BlockAngVel = 5;
	self.BlockingDamageMultiplier = 0.5;
	self.ParriesWithWeapon = true;
	self.Hyperarmor = false;
	
	self.RealGibWoundLimit = 50;
end
