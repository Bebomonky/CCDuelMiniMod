-- Shared by the flintlocks: smoke, and the distant noise of the shot. Runs before RangedSystem, which calls these.

local function smoke(self, preset, velocity, lifetime, gravity)
	local particle = CreateMOSParticle(preset, "Base.rte");
	particle.Pos = self.MuzzlePos;
	particle.Vel = self.Vel + velocity;
	particle.Lifetime = particle.Lifetime * RangeRand(0.9, 1.6) * lifetime;
	particle.AirThreshold = particle.AirThreshold * 0.5;
	particle.GlobalAccScalar = gravity;
	MovableMan:AddParticle(particle);
	return particle;
end

function Create(self)
	self.SmokeTimer = Timer();
	self.SmokePuffTimer = Timer();
	self.SmokePuffDelay = 120;
	self.Smoking = false;
	
	-- Flash in the pan
	self.OnTrigger = function (self, parent)
		local particle = CreateMOSParticle("Small Smoke Ball 1", "Base.rte");
		particle.Pos = self.Pos + self:RotateOffset(Vector(1, -3));
		particle.Vel = self.Vel;
		particle.Lifetime = 600;
		particle.GlobalAccScalar = 0;
		MovableMan:AddParticle(particle);
	end
	
	self.OnFired = function (self, parent)
		local forward = function (speed, spread)
			return Vector(speed * self.FlipFactor, 0):RadRotate(self.RotAngle + math.pi * RangeRand(-spread, spread));
		end
		for i = 1, 10 do
			smoke(self, math.random() < 0.26 and "Tiny Smoke Ball 1" or "Small Smoke Ball 1", forward(77 * RangeRand(0.1, 0.9), 0.05), 3, 0);
			local side = math.random() < 0.5 and 0.5 or -0.5;
			smoke(self, "Tiny Smoke Ball 1", (forward(33 * RangeRand(0.1, 0.9), 0.15):RadRotate(math.pi * side) + forward(22 * RangeRand(0.1, 0.9), 0.15)) * 0.9, 3, 0);
		end
		for i = 1, 30 do
			smoke(self, "Tiny Smoke Ball 1", forward(7 * RangeRand(0.1, 0.9), 0.05), 9, -0.0001);
		end
		for i = 1, 13 do
			local flame = smoke(self, "Flame Smoke 1 Micro", forward(115 * RangeRand(0.9, 1.1), 0.14 * (1 + math.random(0, 3) * 0.3)), 5, 0);
			flame.AirResistance = flame.AirResistance * 2.5;
			flame.Team = self.Team;
			flame.IgnoresTeamHits = true;
		end
		
		self.Smoking = true;
		self.SmokePuffDelay = 120;
		self.SmokeTimer:Reset();
		
		-- Indoors if there's something overhead in most directions
		local open = 0;
		for _, angle in ipairs({-45, -22.5, 0, 22.5, 45}) do
			if SceneMan:CastObstacleRay(self.Pos, Vector(0, -700):DegRotate(angle), Vector(), Vector(), self.RootID, self.Team, 128, 7) < 0 then
				open = open + 1;
			end
		end
		if open >= 2 then
			self.OutdoorsSound:Play(self.Pos);
		else
			self.IndoorsSound:Play(self.Pos);
		end
	end
	
	self.OnUpdate = function (self, parent)
		-- Only some know how to load one of these. The others get a single shot, and then it's a club.
		if parent and self:IsReloading() and parent:IsInGroup("No Muskets") then
			-- A moment after the shot, before the first loading sound
			if not self.SwitchedToClub and self.LoadTimer:IsPastSimMS(600) then
				self.SwitchedToClub = true;
				-- As in FlintlockPie.lua
				local path = "Valiance.rte/Devices/Weapons/Ranged/Shared/FlintlockSwitch.lua";
				if parent:HasScript(path) then
					parent:EnableScript(path);
				else
					parent:AddScript(path);
				end
				parent:SendMessage("Valiance_CannotReload");
			end
		else
			self.SwitchedToClub = false;
		end
		
		-- The barrel keeps smoking for a while
		if self.Smoking and self.SmokePuffTimer:IsPastSimMS(self.SmokePuffDelay) then
			self.SmokePuffTimer:Reset();
			self.SmokePuffDelay = self.SmokePuffDelay + 5;
			self.Smoking = not self.SmokeTimer:IsPastSimMS(6700);
			local puff = CreateMOSParticle("Tiny Smoke Ball 1", "Base.rte");
			puff.Pos = self.MuzzlePos;
			puff.Lifetime = puff.Lifetime * RangeRand(0.3, 1.2);
			puff.Vel = self.Vel * 0.1;
			puff.GlobalAccScalar = RangeRand(-0.4, -0.36);
			MovableMan:AddParticle(puff);
		end
	end
end
