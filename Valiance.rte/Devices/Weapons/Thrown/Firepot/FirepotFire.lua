-- The burning puddle left by a firepot: a handful of blobs of fuel that spill out, settle and heat up everybody near them.
-- Bigger fires have a stats script before this one, that changes some of these.

function Create(self)
	-- How far fuel can spill, and how far away from it people get hot, from when it's about to go out to when it's fresh
	self.BlobCount = self.BlobCount or 12;
	self.SpillSpeed = self.SpillSpeed or 12.5;
	self.SpillHeight = self.SpillHeight or 3;
	self.SpillRange = self.SpillRange or 160;
	self.BurnRangeMin = 39;
	self.BurnRangeMax = 78;
	-- Heat added per second by each blob, doubled while it's fresh. At 90, people catch fire.
	self.BurnRate = 3;
	
	self.LoopSound = self.LoopSound or CreateSoundContainer("BurnLoop Valiance Firepot", "Valiance.rte");
	self.EndSound = self.EndSound or CreateSoundContainer("BurnEnd Valiance Firepot", "Valiance.rte");
	self.LoopSound:Play(self.Pos);
	
	self.Origin = Vector(self.Pos.X, self.Pos.Y);
	self.BurnTime = self.Lifetime - 1000;
	self.Fuel = {};
	for i = 1, self.BlobCount do
		table.insert(self.Fuel, {
			Pos = Vector(self.Pos.X, self.Pos.Y),
			Vel = Vector(self.SpillSpeed * ((i - 1) / (self.BlobCount - 1) - 0.5) + RangeRand(-1, 1), RangeRand(-self.SpillHeight, 0)),
			Bounces = math.random(6, 8),
			Lifetime = self.BurnTime - math.random(0, 1000),
			SmokeTimer = Timer(),
			SmokeDelay = math.random(100, 600),
			Spin = math.random(0, 5),
		});
	end
end

local function spill(self, blob)
	blob.Vel = (blob.Vel + SceneMan.GlobalAcc * TimerMan.DeltaTimeSecs * 0.65) / (1 + TimerMan.DeltaTimeSecs * 1.5);
	blob.Pos = blob.Pos + blob.Vel * GetPPM() * TimerMan.DeltaTimeSecs;
	
	-- Feel around for the ground, and get pushed out of it
	local hits = 0;
	blob.Spin = blob.Spin + 0.5;
	for i = 1, 6 do
		local feeler = Vector(3, 0):RadRotate(math.pi / 3 * (i + blob.Spin));
		if SceneMan:GetTerrMatter(blob.Pos.X + feeler.X, blob.Pos.Y + feeler.Y) ~= rte.airID then
			hits = hits + 1;
			feeler:SetMagnitude(1);
			blob.Pos = blob.Pos - feeler;
			blob.Vel = (blob.Vel - feeler * math.min(blob.Vel.Magnitude, 2)) / (1 + TimerMan.DeltaTimeSecs * 2);
		end
	end
	blob.Bounces = blob.Bounces - hits * 0.5;
	if blob.Bounces < 0 then
		blob.Settled = true;
	end
	if hits == 6 or SceneMan:ShortestDistance(self.Origin, blob.Pos, SceneMan.SceneWrapsX).Magnitude > self.SpillRange then
		blob.Out = true;
	end
end

local function burnEffects(blob, strength)
	for i = 1, math.random(1, 2) do
		local flame = CreateMOSParticle("Firepot Flame Valiance", "Valiance.rte");
		flame.Pos = blob.Pos + Vector(RangeRand(-2, 2), RangeRand(-2, 2));
		flame.Vel = Vector(RangeRand(-5, 5), RangeRand(-5, 5));
		flame.Lifetime = flame.Lifetime * RangeRand(0.7, 1.7) * 0.5 * (0.5 + strength) * math.random(1, 3) * RangeRand(0.15, 0.3);
		if math.random(1, 3) == 1 then
			flame.GlobalAccScalar = RangeRand(0.2, 0.5);
			flame.Lifetime = flame.Lifetime * 4;
		end
		MovableMan:AddParticle(flame);
	end
	if math.random(1, 2) == 1 then
		local smoke = CreateMOSParticle("Explosion Smoke 1", "Base.rte");
		smoke.Pos = blob.Pos + Vector(RangeRand(-2, 2), RangeRand(-2, 2));
		smoke.Vel = Vector(RangeRand(-1.75, 1.75), RangeRand(-5, 5));
		smoke.Lifetime = smoke.Lifetime * RangeRand(1.4, 2.6) * (0.5 + strength);
		MovableMan:AddParticle(smoke);
	end
end

function Update(self)
	if self.Age > self.BurnTime then
		self.ToDelete = true;
	elseif self.Age > self.BurnTime - 2000 and not self.Ending then
		self.Ending = true;
		self.LoopSound:FadeOut(500);
		self.EndSound:Play(self.Pos);
	end
	
	local actors = {};
	for actor in MovableMan.Actors do
		if IsAHuman(actor) and SceneMan:ShortestDistance(self.Origin, actor.Pos, SceneMan.SceneWrapsX).Magnitude < self.SpillRange + self.BurnRangeMax then
			table.insert(actors, {Actor = actor, Heat = 0});
		end
	end
	
	for _, blob in ipairs(self.Fuel) do
		if not blob.Out then
			if not blob.Settled then
				spill(self, blob);
			end
			local distance = SceneMan:ShortestDistance(self.Origin, blob.Pos, SceneMan.SceneWrapsX).Magnitude;
			-- Fuel that spilled further is spread thinner
			local strength = 1 - self.Age / (blob.Lifetime * (1 - distance / self.SpillRange / 2));
			if strength <= 0 then
				blob.Out = true;
			else
				if blob.SmokeTimer:IsPastSimMS(blob.SmokeDelay * (1 + (1 - strength) ^ 2)) then
					blob.SmokeTimer:Reset();
					blob.SmokeDelay = math.random(100, 600);
					burnEffects(blob, strength);
				end
				local range = self.BurnRangeMin + (self.BurnRangeMax - self.BurnRangeMin) * strength;
				for _, entry in ipairs(actors) do
					if SceneMan:ShortestDistance(blob.Pos, entry.Actor.Pos, SceneMan.SceneWrapsX).Magnitude <= range then
						entry.Heat = entry.Heat + self.BurnRate * TimerMan.DeltaTimeSecs * (1 + strength ^ 2);
					end
				end
			end
		end
	end
	
	for _, entry in ipairs(actors) do
		if entry.Heat > 0 then
			if not entry.Actor:NumberValueExists("Valiance_Heat") then
				entry.Actor:AddAttachable(CreateAttachable("Burning Valiance", "Valiance.rte"));
			end
			entry.Actor:SetNumberValue("Valiance_Heat", entry.Actor:GetNumberValue("Valiance_Heat") + entry.Heat);
		end
	end
end

function Destroy(self)
	self.LoopSound:Stop();
end
