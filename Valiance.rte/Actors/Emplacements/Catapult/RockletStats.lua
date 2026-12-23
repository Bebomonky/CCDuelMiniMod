-- Settings for a piece of a rock cluster. Everything else is in Payload.lua.
function Create(self)
	self.PayloadFlySound = CreateSoundContainer("RockletFlight Valiance Catapult", "Valiance.rte");
	self.PayloadDust = 12;
	-- Strength and range of the shockwave, the range in pixels
	self.PayloadBlastStrength = 250;
	self.PayloadBlastRange = 60;
end
