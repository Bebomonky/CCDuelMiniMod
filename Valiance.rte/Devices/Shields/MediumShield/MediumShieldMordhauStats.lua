-- See WoodKiteMordhauStats.lua for what all of these do.
-- Sounds and dents come from Shields/Shared/Shield.lua, since they depend on what the shield is made of.
function Create(self)
	self.ShieldName = "MediumShield";
	-- Pitch of the drop and equip sounds
	self.SoundPitch = 1.0;
	
	self.BlockingAnimation = true;
	self.BlockingStanceOffset = Vector(8, -8);
	self.IdleRotationTarget = 5;
	self.BlockingRotationTarget = 25;
	self.BlockAngVel = 5;
	self.BlockingDamageMultiplier = 0.5;
	self.ParriesWithWeapon = true;
	self.Hyperarmor = false;
	
	self.RealGibWoundLimit = 25;
	
	-- Pieces that break off by themselves: where they are, and how many wounds they take.
	-- FrameAdd is added to the frame when it's gone.
	self.Parts = {
		{Top = -99, Bottom = -6, WoundLimit = 19, FrameAdd = 1},
		{Top = 4, Bottom = 99, WoundLimit = 19, FrameAdd = 2},
	};
end
