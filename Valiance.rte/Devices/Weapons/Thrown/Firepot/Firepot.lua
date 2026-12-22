function Create(self)
	self.EquipSound = CreateSoundContainer("Ranged Equip Valiance", "Valiance.rte");
	self.EquipSound.Pitch = 1.3;
	self.IdleSound = CreateSoundContainer("IdleBurn Valiance Firepot", "Valiance.rte");
	self.ThrowSound = CreateSoundContainer("Throw Valiance Firepot", "Valiance.rte");
	self.FlySound = CreateSoundContainer("LitFlyLoop Valiance Firepot", "Valiance.rte");
	self.ExplodeSound = CreateSoundContainer("Explode Valiance Firepot", "Valiance.rte");
end

function OnAttach(self, newParent)
	self.EquipSound:Play(self.Pos);
end

function Update(self)
	if not self.Lit and self:IsActivated() then
		self.Lit = true;
		self.IdleSound:Play(self.Pos);
	end
	if self.Lit then
		self.IdleSound.Pos = self.Pos;
		if not self.Flying and not self:IsAttached() then
			self.Flying = true;
			self.ThrowSound:Play(self.Pos);
			self.FlySound:Play(self.Pos);
		end
		self.FlySound.Pos = self.Pos;
		self.FlySound.Volume = math.min(self.Vel.Magnitude / 25, 0.95) + 0.05;
		self.FlySound.Pitch = self.Vel.Magnitude / 25 + 0.5;
		
		if math.random() < 0.3 then
			local flame = CreateMOSParticle(math.random() < 0.3 and "Fire Puff Small" or "Flame Smoke 2", "Base.rte");
			flame.Pos = self.Pos + self:RotateOffset(Vector(0, -5));
			flame.Vel = self.Vel + Vector(math.random(), 0):RadRotate(math.random() * math.pi * 2);
			flame.Lifetime = flame.Lifetime * RangeRand(0.5, 1);
			MovableMan:AddParticle(flame);
		end
	end
end

function Destroy(self)
	self.FlySound:Stop();
	self.IdleSound:Stop();
	
	-- Only burns if it was lit. Otherwise it just makes a mess.
	if self.Lit and not self.ToSettle then
		self.ExplodeSound:Play(self.Pos);
		
		local explosion = CreateMOSRotating("Firepot Explosion Valiance", "Valiance.rte");
		explosion.Pos = self.Pos;
		explosion.Vel = self.Vel;
		MovableMan:AddParticle(explosion);
		explosion:GibThis();
		
		local fire = CreateMOSRotating("Firepot Fire Valiance", "Valiance.rte");
		fire.Pos = self.Pos;
		MovableMan:AddParticle(fire);
	end
end
