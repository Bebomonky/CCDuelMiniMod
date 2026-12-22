-- Charging: kicking while sprinting, for those with ValianceCanCharge in their stats script. Runs into people, throws them and knocks them down.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");
local Charge = {};

function Charge.Create(self)
	self.ValianceCharging = false;
	self.ValianceChargeDuration = 3000;
	self.ValianceChargeTimer = Timer();
	self.ValianceChargeSprintMultiplier = self.ValianceAHumanSprintMultiplier;
	-- How far into speeding up from a walk to a full sprint a player can charge, from 0 to 1. The computer waits for the full sprint
	self.ValianceChargePlayerSprintFactor = 0.25;
	-- Losing more speed than this ends the charge
	self.ValianceChargeSlowdown = 0.1;
	
	self.ValianceChargeHitSound = Shared.CreateSound(self, "Charge Hit");
	self.ValianceChargeBlockSound = Shared.CreateSound(self, "Kick Block");
end

local function stop(self)
	self.ValianceCharging = false;
	self.ValianceAHumanSprintMultiplier = self.ValianceChargeSprintMultiplier;
	self.ValianceAHumanCurrentMoveMultiplier = self.ValianceAHumanWalkMultiplier;
	self:RemoveNumberValue("Valiance_Charging");
end

local function maybeHurtSelf(self, chance)
	local woundName = self:GetEntryWoundPresetName();
	if woundName ~= "" and math.random() < chance then
		self:AddWound(CreateAEmitter(woundName), Vector(), true);
	end
end

local function hitSomething(self, mo, hitPos)
	local wounds = math.floor((4 + Shared.GetWeight(self, 20)) * math.max(1, self.Vel.Magnitude / 18));
	if Shared.IsBlocked(self, mo, hitPos, wounds) then
		self.ValianceChargeBlockSound:Play(hitPos);
		self.Vel = Vector(-2 * self.FlipFactor, self.Vel.Y);
		return;
	end
	
	self.ValianceChargeHitSound:Play(hitPos);
	local root = mo:GetRootParent();
	if IsActor(root) then
		local actor = ToActor(root);
		actor.Vel = actor.Vel + self.Vel * math.min(Shared.GetWeight(self, 50), 3);
		if actor.Status == Actor.STABLE then
			actor.Status = Actor.UNSTABLE;
		end
		Shared.Flinch(actor);
	end
	maybeHurtSelf(self, Shared.IsMadeOfFlesh(mo) and 0.1 or 0.2);
	Shared.Hurt(self, mo, hitPos, wounds, true);
end

local function hitTerrain(self, hitPos)
	local kinds = CompliSoundTerrainIDs;
	local kind = kinds and kinds[SceneMan:GetTerrMatter(hitPos.X, hitPos.Y)] or "Concrete";
	local sounds = self.CompliSoundActorTerrainSounds.ImpactHeavy;
	(sounds[kind] or sounds.Concrete):Play(self.Pos);
	if self.CompliSoundActorImpactHeavyCallback then
		self.CompliSoundActorImpactHeavyCallback(self);
	end
	maybeHurtSelf(self, 0.2);
end

local function getNeededMultiplier(self)
	local walk, sprint = self.ValianceAHumanWalkMultiplier, self.ValianceChargeSprintMultiplier;
	return self:IsPlayerControlled() and walk + (sprint - walk) * self.ValianceChargePlayerSprintFactor or sprint;
end

function Charge.Update(self)
	if not self.ValianceCharging then
		-- Comes before the kick, so taking the input away means no kick
		if self.ValianceCanCharge and self.ValianceKickInput and self.Status == Actor.STABLE and self.CompliSoundActorSprinting and not self.ValianceKicking and not self.ValianceLedgeGrabbing
		and self.ValianceAHumanCurrentMoveMultiplier >= getNeededMultiplier(self) then
			self.ValianceKickInput = false;
			self.ValianceCharging = true;
			self.ValianceChargeTimer:Reset();
			self.ValianceChargeMinMultiplier = self.ValianceAHumanCurrentMoveMultiplier - self.ValianceChargeSlowdown;
			self.ValianceAHumanSprintMultiplier = self.ValianceChargeSprintMultiplier * 1.3;
			self:SetNumberValue("Valiance_Charging", 1);
			self.ValianceAHumanFoleySounds.Attack:Play(self.Pos);
			self:SendMessage("Valiance_MoveShout", "AttackExtreme");
		end
		return;
	end
	
	if self.Status ~= Actor.STABLE or self.Health <= 0 or self.ValianceChargeTimer:IsPastSimMS(self.ValianceChargeDuration) or self.ValianceAHumanCurrentMoveMultiplier < self.ValianceChargeMinMultiplier then
		stop(self);
		return;
	end
	
	-- Only when running forward
	if self.Vel.X * self.FlipFactor < 2 then
		return;
	end
	local ray = Vector(18 * self.FlipFactor, 0):RadRotate(self.RotAngle + self:GetAimAngle(false) / 4 * self.FlipFactor);
	local mo, hitPos = Shared.Look(self, self.Pos + Vector(0, -7), ray);
	if mo then
		if (self.Vel.X - mo:GetRootParent().Vel.X) * self.FlipFactor >= 2 then
			hitSomething(self, mo, hitPos);
			stop(self);
		end
	elseif hitPos then
		hitTerrain(self, hitPos);
		stop(self);
	end
end

return Charge;
