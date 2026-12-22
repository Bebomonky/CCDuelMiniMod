-- Kicking: the primary actor hotkey. Interrupts and pushes back whoever it hits, and knocks them down if it hits the head.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");
local Kick = {};

function Kick.Create(self)
	self.ValianceKicking = false;
	self.ValianceKickDefaultDuration = 1000;
	self.ValianceKickDuration = self.ValianceKickDefaultDuration;
	self.ValianceKickTimer = Timer();
	self.ValianceKickCooldown = 1000;
	self.ValianceKickCooldownTimer = Timer();
	self.ValianceKickRecoil = 0.5;
	
	self.ValianceKickHitSound = Shared.CreateSound(self, "Kick Hit");
	self.ValianceKickBlockSound = Shared.CreateSound(self, "Kick Block");
	self.ValianceKickTerrainSound = Shared.CreateSound(self, "Kick Terrain");
end

function Kick.ThreadedUpdate(self)
	local controller = self:GetController();
	-- The computer sets this by itself
	if controller:IsState(Controller.ACTOR_PRIMARY_HOTKEYSTART) then
		self.ValianceKickInput = true;
	end
	if self.ValianceKicking then
		Shared.StopFeet(controller);
		Shared.StopHands(controller);
	end
end

-- Swings the leg up and forward, and returns where the tip of the foot is
local function animateLeg(self, leg)
	local factor = math.sin(math.min(self.ValianceKickTimer.ElapsedSimTimeMS / math.max(self.ValianceKickDuration, 1), 1) * math.pi * 0.5);
	local angleOffset = math.pi * 0.35 * (math.sin(math.pow(factor, 1.5) * math.pi) + math.sin(math.pow(factor, 2) * math.pi));
	leg.RotAngle = leg.RotAngle + angleOffset * self.FlipFactor;
	
	local lengthFactor = math.max(math.sin(math.sqrt(1 - factor) * math.pi), math.pow(factor, 2));
	leg.Frame = math.floor(lengthFactor * (leg.FrameCount - 1) + 0.5);
	
	local offsetX = 2 * math.cos(math.pow((1 - factor) * 2, 2) * math.pi);
	local offsetY = 2 * math.sin(math.pow(factor * 2, 2) * math.pi);
	local jointOffset = Vector((leg.JointOffset.X + offsetX) * self.FlipFactor, leg.JointOffset.Y + offsetY):RadRotate(leg.RotAngle);
	leg.Pos = leg.Pos - jointOffset + Vector(jointOffset.X, jointOffset.Y):RadRotate(-angleOffset * leg.FlipFactor);
	
	local foot = leg.Foot;
	if not foot then
		return nil;
	end
	foot.RotAngle = leg.RotAngle + math.pi * 0.5 * factor * self.FlipFactor;
	foot.Pos = leg.Pos + Vector(foot.ParentOffset.X * leg.FlipFactor * lengthFactor, foot.ParentOffset.Y):RadRotate(leg.RotAngle) - Vector(foot.JointOffset.X * leg.FlipFactor * lengthFactor, foot.JointOffset.Y):RadRotate(foot.RotAngle);
	return foot.Pos + Vector(5 * self.FlipFactor * math.sin(factor * math.pi), 0);
end

local function hitSomething(self, mo, hitPos)
	self.Vel = self.Vel + Vector(-3 * self.FlipFactor, -3);
	
	local wounds = math.floor((3 + Shared.GetWeight(self, 40)) * math.max(1, self.Vel.Magnitude / 18));
	local root = mo:GetRootParent();
	
	-- Raised fists and other kicks stop it too
	if (IsArm(mo) and root:NumberValueExists("Valiance_FistsBlocking")) or (IsLeg(mo) and root:NumberValueExists("Valiance_Kicking")) then
		self.ValianceKickTerrainSound:Play(hitPos);
		return;
	end
	if Shared.IsBlocked(self, mo, hitPos, wounds) then
		self.ValianceKickBlockSound:Play(hitPos);
		return;
	end
	
	if IsHeldDevice(mo) then
		self.ValianceKickBlockSound:Play(hitPos);
	else
		self.ValianceKickHitSound:Play(hitPos);
	end
	if IsActor(root) then
		local actor = ToActor(root);
		local isHead = Shared.IsHeadOf(mo, actor);
		actor.Vel = actor.Vel + Vector(3 * self.FlipFactor * math.min(Shared.GetWeight(self, 50), 3), -3);
		Shared.Flinch(actor);
		if isHead and actor.Status == Actor.STABLE then
			actor.Status = Actor.UNSTABLE;
		end
	end
	Shared.Hurt(self, mo, hitPos, wounds, false);
end

function Kick.Update(self)
	local leg = self.FGLeg or self.BGLeg;
	local wantsToKick = self.ValianceKickInput;
	self.ValianceKickInput = false;
	
	if not leg or self.Status >= Actor.INACTIVE or self.Health <= 0 or (self.Status ~= Actor.STABLE and self.ValianceKicking) then
		self.ValianceKicking = false;
		self:RemoveNumberValue("Valiance_Kicking");
		return;
	end
	
	if not self.ValianceKicking then
		if wantsToKick and self.ValianceKickCooldownTimer:IsPastSimMS(self.ValianceKickCooldown) and Shared.CanStart(self) then
			self.ValianceKicking = true;
			self.ValianceKickHasLunged = false;
			self.ValianceKickHasHit = false;
			self.ValianceKickDuration = self.ValianceKickDefaultDuration;
			self.ValianceKickTimer:Reset();
			self:SetNumberValue("Valiance_Kicking", 1);
			
			self.Vel = self.Vel + Vector(-3 * self.FlipFactor, -1) * self.ValianceKickRecoil;
		else
			return;
		end
	end
	
	local footPos = animateLeg(self, leg);
	if footPos and self.ValianceKickTimer:IsPastSimMS(self.ValianceKickDuration * 0.2) and not self.ValianceKickTimer:IsPastSimMS(self.ValianceKickDuration * 0.7) then
		if self.ValianceKickHasHit then
			-- Get the leg back down sooner
			self.ValianceKickDuration = math.max(self.ValianceKickDuration - TimerMan.DeltaTimeSecs * 2000, 0);
		else
			local hip = self.Pos + self:RotateOffset(Vector(leg.ParentOffset.X, 0));
			local mo, hitPos = Shared.LookLow(self, hip, SceneMan:ShortestDistance(hip, footPos, SceneMan.SceneWrapsX));
			if mo then
				self.ValianceKickHasHit = true;
				hitSomething(self, mo, hitPos);
			elseif hitPos then
				self.ValianceKickHasHit = true;
				self.ValianceKickTerrainSound:Play(hitPos);
				self.Vel = self.Vel + Vector(-3 * self.FlipFactor, -3) * self.ValianceKickRecoil;
			end
		end
	end
	
	if not self.ValianceKickHasLunged and self.ValianceKickTimer:IsPastSimMS(self.ValianceKickDuration * 0.1) then
		self.ValianceKickHasLunged = true;
		self.Vel = self.Vel + Vector(6 * self.FlipFactor, -2.5) * self.ValianceKickRecoil;
		self.ValianceAHumanFoleySounds.Jump:Play(self.Pos);
		self:SendMessage("Valiance_MoveShout", "AttackLight");
	end
	
	if self.ValianceKickTimer:IsPastSimMS(self.ValianceKickDuration) then
		self.ValianceKicking = false;
		self.ValianceKickCooldownTimer:Reset();
		self:RemoveNumberValue("Valiance_Kicking");
	end
end

return Kick;
