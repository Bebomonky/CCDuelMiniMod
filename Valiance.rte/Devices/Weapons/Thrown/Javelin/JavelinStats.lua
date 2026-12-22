-- Settings for this weapon. Everything else is in Thrown/Shared/Thrown.lua.
function Create(self)
	-- Wounds dealt by a hit, and how much each of them hurts
	self.ThrowWounds = 6;
	self.WoundMultiplier = 1;
	-- ThrowWounds are dealt at this speed, fewer when slower and up to twice as many when faster
	self.FullDamageSpeed = 36;
	-- Takes off heads and limbs whole
	self.Dismembers = true;
	
	-- Bounces off instead of sticking when slower than this
	self.MinStickSpeed = 6;
	-- How far from its middle the part that sticks in is, from 0 to 1
	self.StickDepth = 0.6;
	-- How long it stays in somebody before falling out, and in the ground before it's gone, in ms
	self.StickTime = RangeRand(4000, 8000);
	self.LieTime = 60000;
	
	-- How quickly the air slows it down
	self.Drag = 0.01;
	
	-- Drawn pointing forward. Held upright, and brought level to throw.
	self.CarryAngle = math.pi / 2;
	
	local sound = function (name)
		return CreateSoundContainer(name .. " Valiance Javelin", "Valiance.rte");
	end
	self.EquipSound = sound("Equip");
	self.BounceSound = sound("Bounce");
	self.ThrowSound = sound("Throw");
	self.FleshSound = sound("Hit Flesh");
	self.MetalSound = sound("Hit Metal");
	self.FlySound = sound("FlyLoop");
	self.TerrainSounds = {};
	for _, name in ipairs({"Concrete", "Dirt", "Sand", "SolidMetal"}) do
		self.TerrainSounds[name] = CreateSoundContainer("Thrown Hit " .. name .. " Valiance", "Valiance.rte");
	end
end
