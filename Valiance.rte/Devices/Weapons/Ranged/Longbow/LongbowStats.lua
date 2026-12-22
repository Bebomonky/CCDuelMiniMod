-- Settings for this bow. Everything else is in Ranged/Shared/Bow.lua.
function Create(self)
	self.ArrowName = "Longbow Arrow Valiance";
	
	-- Time to full draw in ms, and arrow speed at no draw and full draw. Nothing is shot below a quarter draw.
	self.ChargeTime = 2600;
	-- The same for those who are good with bows, like the Archer: actors in the group "Quick Bow Draw"
	self.QuickChargeTime = 1300;
	self.ArrowVelocityMin = 15;
	self.ArrowVelocityMax = 65;
	
	-- Start shaking after holding for this many times ChargeTime, getting worse until the arrow slips at ShakeLimit
	self.ShakeStart = 2;
	self.ShakeStrength = 1.0;
	self.ShakeLimit = 6;
	
	-- Where the string is tied, from the middle of the sprite
	self.StringX = 2;
	self.StringHeight = 14;
	
	self.FireSound2 = CreateSoundContainer("Fire Valiance Longbow", "Valiance.rte");
	self.DrawSound = CreateSoundContainer("Draw Valiance Longbow", "Valiance.rte");
	self.QuickDrawSound = CreateSoundContainer("DrawQuick Valiance Longbow", "Valiance.rte");
	self.EquipSound = CreateSoundContainer("Bow Equip Valiance", "Valiance.rte");
	self.EquipSound.Pitch = 0.9;
end
