-- Settings for this weapon. Everything else is in Thrown/Shared/Thrown.lua.
function Create(self)
	-- Wounds dealt by a hit, and how much each of them hurts
	self.ThrowWounds = 7;
	self.WoundMultiplier = 1;
	-- Takes off heads and limbs whole
	self.Dismembers = true;
	
	-- Bounces off instead of sticking when slower than this
	self.MinStickSpeed = 10;
	-- How far from its middle the part that sticks in is, from 0 to 1
	self.StickDepth = 0.35;
	-- How long it stays in somebody before falling out, and in the ground before it's gone, in ms
	self.StickTime = RangeRand(4000, 8000);
	self.LieTime = 60000;
	
	-- Drawn pointing up, and spins when thrown. StickAngle is how far it's tilted back when it sticks in.
	self.PointsUp = true;
	self.SpinSpeed = 0.6;
	self.StickAngle = math.rad(60);
	self.SpinSoundTime = 220;
	
	local sound = function (name)
		return CreateSoundContainer(name .. " Valiance ThrowingAxe", "Valiance.rte");
	end
	self.EquipSound = sound("Equip");
	self.BounceSound = sound("Bounce");
	self.ThrowSound = sound("Throw");
	self.FleshSound = sound("Hit Flesh");
	self.MetalSound = sound("Hit Metal");
	self.SpinSound = sound("Spin");
	self.TerrainSounds = {};
	for _, name in ipairs({"Concrete", "Dirt", "Sand", "SolidMetal"}) do
		self.TerrainSounds[name] = CreateSoundContainer("Thrown Hit " .. name .. " Valiance", "Valiance.rte");
	end
end
