-- See WoodKiteMordhauStats.lua for what all of these do.
-- Sounds and dents come from Shields/Shared/Shield.lua, since they depend on what the shield is made of.
function Create(self)
	self.ShieldName = "LargeShield";
	-- Pitch of the drop and equip sounds
	self.SoundPitch = 0.9;
	
	self.BlockingAnimation = true;
	self.BlockingStanceOffset = Vector(4, -2);
	self.IdleRotationTarget = 0;
	self.BlockingRotationTarget = 5;
	self.BlockAngVel = 2;
	self.BlockingDamageMultiplier = 0.5;
	self.ParriesWithWeapon = false;
	self.Hyperarmor = false;
	
	self.RealGibWoundLimit = 50;
	
	-- Pieces that break off by themselves: where they are, and how many wounds they take.
	-- It still covers as much without them.
	self.Parts = {
		{Top = -99, Bottom = -1, WoundLimit = 19},
		{Top = 3, Bottom = 99, WoundLimit = 19},
	};
end
