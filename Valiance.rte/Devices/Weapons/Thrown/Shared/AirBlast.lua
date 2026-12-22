-- Shockwave of a bomb: pushes everything around and hurts people, less so further away and behind walls.

function Create(self)
	self.Strength = self.Mass * self.Vel.Magnitude;
	self.Range = self.Lifetime * self.Vel.Magnitude;
end

local function blowApart(actor)
	local parts = {};
	for part in actor.Attachables do
		table.insert(parts, part);
	end
	for _, part in ipairs(parts) do
		local chance = math.random();
		if chance < 0.3 then
			actor:RemoveAttachable(part, true, true);
		elseif chance < 0.7 then
			part:GibThis();
		end
	end
end

function Update(self)
	-- On the first update instead of on creation, to give the fragments a chance to reach people first
	for i = 1, MovableMan:GetMOIDCount() - 1 do
		local mo = MovableMan:GetMOFromID(i);
		if mo and mo.PinStrength == 0 then
			local dist = SceneMan:ShortestDistance(self.Pos, mo.Pos, SceneMan.SceneWrapsX);
			local walls = dist.Magnitude < self.Range and SceneMan:CastStrengthSumRay(self.Pos, self.Pos + dist, 3, rte.airID) or self.Strength;
			if walls < self.Strength then
				local massFactor = math.sqrt(1 + math.abs(mo.Mass));
				local force = dist:SetMagnitude((self.Strength - walls) / (1 + dist.Magnitude * 0.1));
				mo.Vel = mo.Vel + force / massFactor / 2;
				mo.AngularVel = mo.AngularVel - force.X / (massFactor + math.abs(mo.AngularVel));
				mo:AddForce(force * massFactor, Vector());
				
				if IsActor(mo) then
					local actor = ToActor(mo);
					local impulse = force.Magnitude * self.Strength / massFactor - actor.ImpulseDamageThreshold;
					local damage = impulse / (actor.GibImpulseLimit * 0.1 + actor.Material.StructuralIntegrity * 10);
					if damage > 0 then
						actor.Health = actor.Health - damage;
						if actor.Status == Actor.STABLE and damage > actor.Health * 0.7 then
							actor.Status = Actor.UNSTABLE;
						end
					end
					if actor.Health < 5 then
						blowApart(actor);
					end
				end
			end
		end
	end
	self.ToDelete = true;
end
