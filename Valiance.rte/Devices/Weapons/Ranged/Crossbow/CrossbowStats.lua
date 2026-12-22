-- Settings for this weapon. Everything else is in Ranged/Shared/RangedSystem.lua, which also explains LoadSteps.
function Create(self)
	local sound = function (name)
		return CreateSoundContainer(name .. " Valiance Crossbow", "Valiance.rte");
	end
	
	self.LoadSteps = {
		-- Pull the string back
		{prepare = 1300, after = 350, sound = sound("PullBack"), rotation = -60, halfway = true, stance = Vector(4, 7), frames = {0, 3}},
		-- Lock it
		{prepare = 350, after = 400, sound = sound("Lock"), rotation = -40},
		-- Put a bolt in
		{prepare = 400, after = 400, sound = sound("BoltLoad"), rotation = 5, stance = Vector(4, 5), frames = {4, 4}, bump = 1},
	};
	
	-- Time in ms between pulling the trigger and the shot
	self.FireDelay = 0;
	self.PreSound = nil;
	
	-- Recoil from pulling the trigger and from the shot. RecoilMax is in degrees.
	self.TriggerRecoil = 0;
	self.RecoilStrength = 10;
	self.RecoilDamping = 1.0;
	self.RecoilMax = 2;
	
	self.EmptyFrame = 0;
	self.LoadedFrame = 4;
	
	self.EquipSound = CreateSoundContainer("Ranged Equip Valiance", "Valiance.rte");
	self.EquipSound.Pitch = 1.0;
	
	self.TwangSound = sound("TwangSweetener");
	self.OnFired = function (self, parent)
		self.TwangSound.Pitch = RangeRand(0.95, 1.05);
		self.TwangSound:Play(self.Pos);
	end
end
