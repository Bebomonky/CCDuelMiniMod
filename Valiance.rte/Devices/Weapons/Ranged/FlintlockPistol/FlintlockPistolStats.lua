-- Settings for this weapon. Everything else is in Ranged/Shared/RangedSystem.lua, which also explains LoadSteps.
function Create(self)
	local sound = function (name)
		return CreateSoundContainer(name .. " Valiance FlintlockPistol", "Valiance.rte");
	end
	
	self.LoadSteps = {
		-- Cock the hammer
		{prepare = 700, after = 450, sound = sound("Cock"), rotation = 15},
		-- Bite the cartridge open
		{prepare = 450, after = 200, sound = sound("PaperRip"), rotation = 15},
		-- Prime the pan
		{prepare = 200, after = 450, sound = sound("PowderTap"), rotation = 5, rotationSpeed = 9, stance = Vector(4, 5), resume = 2},
		-- Pour the powder
		{prepare = 700, after = 450, sound = sound("PowderPour"), rotation = 50, stance = Vector(7, 7)},
		-- Push the paper and shot in
		{prepare = 400, after = 450, sound = sound("PaperInsert"), rotation = 60, rotationSpeed = 5, stance = Vector(6, 7)},
		-- Take the ramrod out
		{prepare = 300, after = 350, sound = sound("RamRodTake"), rotation = 60, stance = Vector(7, 8)},
		-- Ram the shot down
		{prepare = 350, after = 250, sound = sound("RamRodInsert"), rotation = 75, stance = Vector(8, 9)},
		-- Again
		{prepare = 200, after = 200, sound = sound("RamRodRam"), rotation = 75, bump = 1},
		-- And again
		{prepare = 200, after = 350, sound = sound("RamRodRam"), rotation = 75, bump = 1},
		-- Pull the ramrod out
		{prepare = 350, after = 600, sound = sound("RamRodRemove"), rotation = 75},
		-- Put it back
		{prepare = 550, after = 600, sound = sound("RamRodReplace"), rotation = 40, rotationSpeed = 9, stance = Vector(6, 7)},
	};
	
	-- Time in ms between pulling the trigger and the shot
	self.FireDelay = 50;
	self.PreSound = sound("Pre");
	
	-- Recoil from pulling the trigger and from the shot. RecoilMax is in degrees.
	self.TriggerRecoil = 0;
	self.RecoilStrength = 35;
	self.RecoilDamping = 1.0;
	self.RecoilMax = 3;
	
	self.EmptyFrame = 0;
	self.LoadedFrame = 0;
	
	self.EquipSound = CreateSoundContainer("Ranged Equip Valiance", "Valiance.rte");
	self.EquipSound.Pitch = 1.1;
	
	self.OutdoorsSound = sound("NoiseOutdoors");
	self.IndoorsSound = sound("NoiseIndoors");
end
