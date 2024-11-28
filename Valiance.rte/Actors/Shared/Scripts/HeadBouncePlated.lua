function Create(self)
	self.bounceSound = CreateSoundContainer("Head Bounce Plated Valiance", "Valiance.rte");
	
	self.impactTimer = Timer();
	self.impactCooldown = 0;	
end

function OnDetach(self)
	self.toBounce = true;
end

function OnCollideWithTerrain(self, terrainID)
	if self.toBounce then
		if self.TravelImpulse.Magnitude > 25 and self.impactTimer:IsPastSimMS(self.impactCooldown) then
			self.impactCooldown = 400;
			self.impactTimer:Reset();
		
			self.bounceSound:Play(self.Pos);
		end
	end
end