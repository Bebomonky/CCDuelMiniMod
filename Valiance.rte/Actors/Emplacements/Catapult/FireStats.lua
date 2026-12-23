-- Settings for the fire of a barrel. Everything else is in Thrown/Firepot/FirepotFire.lua.
function Create(self)
	self.BlobCount = 35;
	self.SpillSpeed = 22;
	self.SpillHeight = 6;
	self.SpillRange = 260;
	self.LoopSound = CreateSoundContainer("FireLoop Valiance Catapult", "Valiance.rte");
	self.EndSound = CreateSoundContainer("FireEnd Valiance Catapult", "Valiance.rte");
end
