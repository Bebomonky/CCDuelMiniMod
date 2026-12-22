-- Settings for this bomb. Everything else is in Thrown/Shared/Bomb.lua, and what flies out of it is in the ini.
function Create(self)
	-- How long the fuse burns, in ms. Keep it below TriggerDelay in the ini, which goes off no matter what.
	self.FuseTime = RangeRand(4000, 8000);
	
	local sound = function (name)
		return CreateSoundContainer(name .. " Valiance", "Valiance.rte");
	end
	self.EquipSound = sound("Ranged Equip");
	self.LightSound = CreateSoundContainer("FuseLight Valiance Blackpowder", "Valiance.rte");
	self.FuseSound = sound("Bomb Fuse");
	self.ExplodeNoseSound = sound("Bomb ExplodeNose");
	self.OutdoorsSound = sound("Bomb ExplodeOutdoors");
	self.IndoorsSound = sound("Bomb ExplodeIndoors");
	self.BounceSounds = {};
	for _, name in ipairs({"Concrete", "Dirt", "Sand", "SolidMetal"}) do
		self.BounceSounds[name] = sound("Bomb Bounce " .. name);
	end
end
