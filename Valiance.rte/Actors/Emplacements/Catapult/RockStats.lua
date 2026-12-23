-- Settings for the large rock, and for the cluster before it falls apart. Everything else is in Payload.lua.
function Create(self)
	self.PayloadFlySound = CreateSoundContainer("RockFlight Valiance Catapult", "Valiance.rte");
	self.PayloadBurstSound = CreateSoundContainer("RockBurst Valiance Catapult", "Valiance.rte");
	self.PayloadDust = 90;
	-- Strength and range of the shockwave, the range in pixels
	self.PayloadBlastStrength = 1000;
	self.PayloadBlastRange = 190;
end
