-- Attached to people by fire. Whatever is burning them adds to their Valiance_Heat number value, and this hurts them for it.

function Create(self)
	-- Damage for every this much heat gained, and the heat at which they catch fire for good
	self.DamageStep = 15;
	self.StepDamage = 6;
	self.IgniteHeat = 90;
	-- Damage per second for a 100 kg person on fire
	self.BurningDamage = 35;
	
	self.SingeSound = CreateSoundContainer("Burning Singe Valiance", "Valiance.rte");
	self.IgniteSound = CreateSoundContainer("Burning Ignite Valiance", "Valiance.rte");
	self.LoopSound = CreateSoundContainer("Burning Loop Valiance", "Valiance.rte");
	self.EndSound = CreateSoundContainer("Burning End Valiance", "Valiance.rte");
	
	self.LastHeat = 0;
	self.Gained = 0;
	self.CoolTimer = Timer();
	self.EffectTimer = Timer();
	self.EffectDelay = 0;
end

local function effects(actor, heat)
	local parts = {actor.FGFoot or false, actor.BGFoot or false};
	local particles = {"Flame Smoke 2"};
	if heat > 25 then
		table.insert(parts, actor.FGLeg or false);
		table.insert(parts, actor.BGLeg or false);
	end
	if heat > 60 then
		table.insert(parts, actor);
		table.insert(particles, "Explosion Smoke 1");
	end
	if heat > 75 then
		table.insert(parts, actor.FGArm or false);
		table.insert(parts, actor.BGArm or false);
		table.insert(parts, actor.Head or false);
		table.insert(particles, "Firepot Flame Valiance");
	end
	for _, part in ipairs(parts) do
		if part then
			for i = 1, math.random(1, 3) do
				local name = particles[math.random(#particles)];
				local particle = CreateMOSParticle(name, string.find(name, "Valiance") and "Valiance.rte" or "Base.rte");
				particle.Lifetime = math.random(250, 600);
				particle.Vel = part.Vel + Vector(0, -1) + Vector(math.random(), 0):RadRotate(math.random() * math.pi * 2);
				particle.Pos = part.Pos + Vector(math.random(-2, 2), -math.random(0, 4));
				MovableMan:AddParticle(particle);
			end
		end
	end
end

function Update(self)
	local actor = self:GetParent();
	if not actor or not IsAHuman(actor) then
		self.ToDelete = true;
		return;
	end
	actor = ToAHuman(actor);
	
	local heat = math.min(actor:GetNumberValue("Valiance_Heat"), 100);
	if heat > self.LastHeat then
		self.Gained = self.Gained + heat - self.LastHeat;
		self.CoolTimer:Reset();
	end
	
	if actor.Status ~= Actor.DEAD and actor.Status ~= Actor.DYING then
		if self.OnFire then
			actor.Health = actor.Health - self.BurningDamage * TimerMan.DeltaTimeSecs / (actor.Mass / 100);
		elseif heat > self.IgniteHeat then
			self.OnFire = true;
			self.IgniteSound:Play(self.Pos);
			self.LoopSound:Play(self.Pos);
		elseif self.Gained > self.DamageStep then
			self.Gained = self.Gained - self.DamageStep;
			actor.Health = actor.Health - self.StepDamage;
			actor:FlashWhite(30);
			self.SingeSound:Play(self.Pos);
		end
	end
	self.LoopSound.Pos = self.Pos;
	
	if heat > 5 and self.EffectTimer:IsPastSimMS(self.EffectDelay) then
		self.EffectTimer:Reset();
		self.EffectDelay = math.random(100, 300);
		effects(actor, heat);
	end
	
	if not self.OnFire and self.CoolTimer:IsPastSimMS(300) then
		heat = heat / (1 + TimerMan.DeltaTimeSecs * 1.3);
		if heat < 1 then
			actor:RemoveNumberValue("Valiance_Heat");
			self.ToDelete = true;
			return;
		end
	end
	self.LastHeat = heat;
	actor:SetNumberValue("Valiance_Heat", heat);
end

function Destroy(self)
	if self.OnFire then
		self.LoopSound:Stop();
		self.EndSound:Play(self.Pos);
	end
end
