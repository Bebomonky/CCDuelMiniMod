-- Settings for this weapon. Everything else is in Ranged/Shared/RangedSystem.lua, which also explains LoadSteps.
function Create(self)
	local sound = function (name)
		return CreateSoundContainer(name .. " Valiance Arbalest", "Valiance.rte");
	end
	
	self.LoadSteps = {
		-- Attach the crank
		{prepare = 2000, after = 200, sound = sound("Attach"), rotation = -60, halfway = true, stance = Vector(4, 7)},
		-- Wind it up
		{prepare = 180, after = 3650, sound = sound("PullBack"), rotation = -80, frames = {0, 3}},
		-- Lock it
		{prepare = 50, after = 500, sound = sound("Lock"), rotation = -75},
		-- Take the crank off
		{prepare = 500, after = 900, sound = sound("Detach"), rotation = -75},
		-- Put a bolt in
		{prepare = 900, after = 500, sound = sound("BoltLoad"), rotation = 5, stance = Vector(4, 5), frames = {4, 4}, bump = 1},
	};
	
	-- Time in ms between pulling the trigger and the shot
	self.FireDelay = 135;
	self.PreSound = sound("Pre");
	
	-- Recoil from pulling the trigger and from the shot. RecoilMax is in degrees.
	self.TriggerRecoil = 20;
	self.RecoilStrength = 40;
	self.RecoilDamping = 0.25;
	self.RecoilMax = 2;
	
	self.EmptyFrame = 0;
	self.LoadedFrame = 4;
	-- How long the bow takes to snap forward, in ms
	self.FiringFrames = 200;
	
	self.EquipSound = CreateSoundContainer("Ranged Equip Valiance", "Valiance.rte");
	self.EquipSound.Pitch = 1.0;
end
