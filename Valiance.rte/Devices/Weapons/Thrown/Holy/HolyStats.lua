-- Settings for this bomb. Everything else is in Thrown/Shared/Bomb.lua, and what flies out of it is in the ini.
function Create(self)
	-- How long the fuse burns, in ms. Keep it below TriggerDelay in the ini, which goes off no matter what.
	self.FuseTime = 7500;
	-- Pulling the pin
	self.OnLit = function (self)
		self.Frame = 1;
		local pin = CreateMOSRotating("Holy Pin Valiance", "Valiance.rte");
		pin.Pos = self.Pos + self:RotateOffset(Vector(0, -5));
		pin.Vel = self.Vel + Vector(-2 * self.FlipFactor, -4);
		MovableMan:AddParticle(pin);
	end
	
	local sound = function (name)
		return CreateSoundContainer(name .. " Valiance", "Valiance.rte");
	end
	self.EquipSound = sound("Ranged Equip");
	self.LightSound = CreateSoundContainer("FuseLight Valiance Holy", "Valiance.rte");
	self.FuseSound = sound("Bomb Fuse");
	self.ExplodeNoseSound = sound("Bomb ExplodeNose");
	self.OutdoorsSound = sound("Bomb ExplodeOutdoors");
	self.IndoorsSound = sound("Bomb ExplodeIndoors");
	self.BounceSounds = {};
	for _, name in ipairs({"Concrete", "Dirt", "Sand", "SolidMetal"}) do
		self.BounceSounds[name] = sound("Bomb Bounce " .. name);
	end
end
