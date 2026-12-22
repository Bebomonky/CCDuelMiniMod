-- Settings for this bow. Everything else is in Ranged/Shared/Bow.lua.
function Create(self)
	self.ArrowName = "RecurveBow Arrow Valiance";
	
	-- Time to full draw in ms, and arrow speed at no draw and full draw. Nothing is shot below a quarter draw.
	self.ChargeTime = 1200;
	-- The same for those who are good with bows, like the Archer: actors in the group "Quick Bow Draw"
	self.QuickChargeTime = 600;
	self.ArrowVelocityMin = 20;
	self.ArrowVelocityMax = 55;
	
	-- Start shaking after holding for this many times ChargeTime, getting worse until the arrow slips at ShakeLimit
	self.ShakeStart = 3.5;
	self.ShakeStrength = 0.7;
	self.ShakeLimit = 10;
	
	-- Where the string is tied, from the middle of the sprite
	self.StringX = 3;
	self.StringHeight = 10;
	
	self.FireSound2 = CreateSoundContainer("Fire Valiance RecurveBow", "Valiance.rte");
	self.DrawSound = CreateSoundContainer("Draw Valiance RecurveBow", "Valiance.rte");
	self.QuickDrawSound = CreateSoundContainer("DrawQuick Valiance RecurveBow", "Valiance.rte");
	self.EquipSound = CreateSoundContainer("Bow Equip Valiance", "Valiance.rte");
	self.EquipSound.Pitch = 1.0;
end
