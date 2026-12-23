-- Settings for the fire barrel. Everything else is in Payload.lua.
function Create(self)
	self.PayloadFlySound = CreateSoundContainer("BarrelFlight Valiance Catapult", "Valiance.rte");
	self.PayloadBurstSound = CreateSoundContainer("FireStart Valiance Catapult", "Valiance.rte");
	self.PayloadDust = 40;
	self.PayloadBurns = true;
	
	self.PayloadOnBurst = function (self)
		local explosion = CreateMOSRotating("Barrel Explosion Valiance Catapult", "Valiance.rte");
		explosion.Pos = self.Pos;
		MovableMan:AddParticle(explosion);
		explosion:GibThis();
		
		local fire = CreateMOSRotating("Fire Valiance Catapult", "Valiance.rte");
		fire.Pos = self.Pos;
		MovableMan:AddParticle(fire);
	end
end
