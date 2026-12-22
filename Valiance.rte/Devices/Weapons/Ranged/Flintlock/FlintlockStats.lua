-- Settings for this weapon. Everything else is in Ranged/Shared/RangedSystem.lua, which also explains LoadSteps.
function Create(self)
	local sound = function (name)
		return CreateSoundContainer(name .. " Valiance Flintlock", "Valiance.rte");
	end
	
	self.LoadSteps = {
		-- Cock the hammer
		{prepare = 1000, after = 550, sound = sound("Cock"), rotation = 15},
		-- Bite the cartridge open
		{prepare = 550, after = 300, sound = sound("PaperRip"), rotation = 15},
		-- Prime the pan
		{prepare = 300, after = 550, sound = sound("PowderTap"), rotation = 5, rotationSpeed = 9, stance = Vector(4, 5), resume = 2},
		-- Pour the powder
		{prepare = 800, after = 550, sound = sound("PowderPour"), rotation = 50, stance = Vector(7, 7)},
		-- Push the paper and shot in
		{prepare = 500, after = 550, sound = sound("PaperInsert"), rotation = 60, rotationSpeed = 5, stance = Vector(6, 7)},
		-- Take the ramrod out
		{prepare = 400, after = 450, sound = sound("RamRodTake"), rotation = 60, stance = Vector(7, 8)},
		-- Ram the shot down
		{prepare = 450, after = 350, sound = sound("RamRodInsert"), rotation = 75, stance = Vector(8, 9)},
		-- Again
		{prepare = 300, after = 300, sound = sound("RamRodRam"), rotation = 75, bump = 1},
		-- And again
		{prepare = 300, after = 450, sound = sound("RamRodRam"), rotation = 75, bump = 1},
		-- Pull the ramrod out
		{prepare = 450, after = 700, sound = sound("RamRodRemove"), rotation = 75},
		-- Put it back
		{prepare = 650, after = 700, sound = sound("RamRodReplace"), rotation = 40, rotationSpeed = 9, stance = Vector(6, 7)},
	};
	
	-- Time in ms between pulling the trigger and the shot
	self.FireDelay = 150;
	self.PreSound = sound("Pre");
	
	-- Recoil from pulling the trigger and from the shot. RecoilMax is in degrees.
	self.TriggerRecoil = 0;
	self.RecoilStrength = 35;
	self.RecoilDamping = 1.0;
	self.RecoilMax = 3;
	
	self.EmptyFrame = 0;
	self.LoadedFrame = 0;
	
	self.EquipSound = CreateSoundContainer("Ranged Equip Valiance", "Valiance.rte");
	self.EquipSound.Pitch = 1.0;
	
	self.OutdoorsSound = sound("NoiseOutdoors");
	self.IndoorsSound = sound("NoiseIndoors");
end
