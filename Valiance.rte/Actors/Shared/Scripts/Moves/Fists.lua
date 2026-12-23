-- Fighting with bare hands: fire punches, and reload blocks, like with any other weapon.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");
local Fists = {};

function Fists.Create(self)
	self.ValianceFists = {};
	for i, arm in ipairs({self.FGArm or false, self.BGArm or false}) do
		if arm then
			self.ValianceFists[i] = {
				parentOffset = Vector(arm.ParentOffset.X, arm.ParentOffset.Y),
				idleOffset = Vector(arm.HandIdleOffset.X, arm.HandIdleOffset.Y),
				target = Vector(),
				pos = Vector(),
				vel = Vector()
			};
		end
	end
	self.ValianceFistsRaised = false;
	self.ValianceFistsArmSwingRate = self.ArmSwingRate;
	-- "Idle", "Blocking" or "Punching"
	self.ValianceFistsState = "Idle";
	-- The other one goes next, so the first punch comes from the back hand
	self.ValianceFistsPunchingArm = 1;
	self.ValianceFistsPunchDuration = 500;
	self.ValianceFistsPunchTimer = Timer();
	self.ValianceFistsCooldown = 400;
	self.ValianceFistsCooldownTimer = Timer();
	
	self.ValianceFistsSwingSound = Shared.CreateSound(self, "Fists Swing");
	self.ValianceFistsBlockSound = Shared.CreateSound(self, "Fists Block");
	self.ValianceFistsMetalSound = Shared.CreateSound(self, "Fists Hit Metal");
	self.ValianceFistsFleshSound = Shared.CreateSound(self, "Fists Hit Flesh");
end

function Fists.ThreadedUpdate(self)
	local controller = self:GetController();
	self.ValianceFistsPunchInput = controller:IsState(Controller.WEAPON_FIRE);
	self.ValianceFistsBlockInput = controller:IsState(Controller.WEAPON_RELOADHELD) or controller:IsState(Controller.WEAPON_RELOAD);
end

local function getArms(self)
	return {self.FGArm or false, self.BGArm or false};
end

local function lower(self)
	for i, arm in ipairs(getArms(self)) do
		local fist = self.ValianceFists[i];
		if arm and fist then
			arm.ParentOffset = Vector(fist.parentOffset.X, fist.parentOffset.Y);
			arm.HandIdleOffset = Vector(fist.idleOffset.X, fist.idleOffset.Y);
		end
	end
	self.ArmSwingRate = self.ValianceFistsArmSwingRate;
	self.ValianceFistsRaised = false;
	self.ValianceFistsState = "Idle";
	self.ValianceFistsBusy = false;
	self:RemoveNumberValue("Valiance_FistsBlocking");
	self:RemoveNumberValue("Valiance_FistsPunching");
end

local function hitSomething(self, mo, hitPos)
	local root = mo:GetRootParent();
	if IsArm(mo) and root:NumberValueExists("Valiance_FistsBlocking") then
		self.ValianceFistsBlockSound:Play(hitPos);
		return;
	end
	
	local wounds = math.floor((1 + Shared.GetWeight(self, 50)) * math.max(1, self.Vel.Magnitude / 18));
	if Shared.IsBlocked(self, mo, hitPos, wounds) then
		-- Hurts more than it's worth
		self.ValianceFistsCooldown = 800;
		self.ValianceFistsMetalSound:Play(hitPos);
		return;
	end
	
	if Shared.IsMadeOfFlesh(mo) then
		self.ValianceFistsFleshSound:Play(hitPos);
	else
		self.ValianceFistsMetalSound:Play(hitPos);
	end
	if IsActor(root) and not IsHeldDevice(mo) then
		local actor = ToActor(root);
		actor.Vel = actor.Vel + Vector(1.5, 0):RadRotate(self:GetAimAngle(true));
		Shared.Flinch(actor);
	end
	Shared.Hurt(self, mo, hitPos, wounds, false);
end

function Fists.Update(self)
	-- A hand that's holding something is not a fist
	if self.EquippedItem or self.EquippedBGItem or self.Status ~= Actor.STABLE or self.Health <= 0 or self.ValianceLedgeGrabbing or self.ValianceCrewing or not (self.FGArm or self.BGArm) then
		if self.ValianceFistsRaised then
			lower(self);
		end
		return;
	end
	
	local arms = getArms(self);
	if not self.ValianceFistsRaised then
		self.ValianceFistsRaised = true;
		self.ValianceFistsCooldownTimer:Reset();
		for i, arm in ipairs(arms) do
			if arm and self.ValianceFists[i] then
				self.ValianceFists[i].pos = Vector(arm.HandPos.X, arm.HandPos.Y);
				self.ValianceFists[i].vel = Vector();
			end
		end
	end
	
	local aimAngle = self:GetAimAngle(false);
	local strength, shoulder, shoulderSpeed = 90, Vector(), 8;
	
	if self.ValianceFistsState == "Idle" and not self.ValianceKicking then
		if self.ValianceFistsBlockInput then
			self.ValianceFistsState = "Blocking";
			self:SetNumberValue("Valiance_FistsBlocking", 1);
		elseif self.ValianceFistsPunchInput and self.ValianceFistsCooldownTimer:IsPastSimMS(self.ValianceFistsCooldown) then
			local nextArm = 3 - self.ValianceFistsPunchingArm;
			self.ValianceFistsPunchingArm = arms[nextArm] and nextArm or 3 - nextArm;
			self.ValianceFistsState = "Punching";
			self.ValianceFistsBusy = true;
			self.ValianceFistsHasSwung = false;
			self.ValianceFistsHasHit = false;
			self.ValianceFistsCooldown = 400;
			self.ValianceFistsPunchTimer:Reset();
			self:SetNumberValue("Valiance_FistsPunching", 1);
			self.Vel = self.Vel + Vector(-0.9 * self.FlipFactor, -0.3);
		end
	elseif self.ValianceFistsState == "Blocking" and (not self.ValianceFistsBlockInput or self.ValianceKicking) then
		self.ValianceFistsState = "Idle";
		self:RemoveNumberValue("Valiance_FistsBlocking");
	end
	
	local guards = {Vector(7, -4) + Vector(3, 0):RadRotate(self.Age * 0.003), Vector(7, -4) + Vector(0, 2):RadRotate(self.Age * 0.003)};
	if self.ValianceFistsState == "Blocking" then
		guards = {Vector(10, -10), Vector(10, -10)};
		strength, shoulder, shoulderSpeed = 120, Vector(4, 1), 5.5;
	end
	
	if self.ValianceFistsState == "Punching" then
		strength = 180;
		local i = self.ValianceFistsPunchingArm;
		local arm, fist = arms[i], self.ValianceFists[i];
		if arm and fist then
			-- Winds up slowly, then goes very fast
			local factor = math.pow(math.max(math.min(self.ValianceFistsPunchTimer.ElapsedSimTimeMS / self.ValianceFistsPunchDuration, 1), 0.01), 4);
			if not self.ValianceFistsHasSwung and factor > 0.2 then
				self.ValianceFistsHasSwung = true;
				self.ValianceFistsSwingSound:Play(arm.HandPos);
				self.ValianceAHumanFoleySounds.Attack:Play(self.Pos);
				self:SendMessage("Valiance_MoveShout", "AttackLight");
				self.Vel = self.Vel + Vector(2 / (1 + self.Vel.Magnitude), 0):RadRotate(self:GetAimAngle(true)) * math.abs(math.cos(aimAngle));
			end
			
			local reach = math.max(math.sqrt(math.max(math.sin(factor * math.pi), 0)), math.sqrt(math.max(math.sin(factor * factor * math.pi), 0)) * 0.5);
			guards[i] = Vector(5, -4) + Vector(-12, 0) * (1 - factor) + Vector(25, 0):RadRotate(aimAngle) * reach;
			local shoulderTarget = fist.parentOffset + Vector(4 * math.sin((1 - factor) * math.pi), 1);
			arm.ParentOffset = arm.ParentOffset + (shoulderTarget - arm.ParentOffset) * math.min(TimerMan.DeltaTimeSecs * 14, 1);
			
			if self.ValianceFistsHasSwung and not self.ValianceFistsHasHit then
				local from = arm.JointPos;
				local tip = arm.HandPos + Vector(5, 0):RadRotate(self:GetAimAngle(true));
				local mo, hitPos = Shared.Look(self, from, SceneMan:ShortestDistance(from, tip, SceneMan.SceneWrapsX));
				if mo then
					self.ValianceFistsHasHit = true;
					hitSomething(self, mo, hitPos);
				elseif hitPos then
					self.ValianceFistsHasHit = true;
				end
			end
		end
		if self.ValianceFistsPunchTimer:IsPastSimMS(self.ValianceFistsPunchDuration) then
			self.ValianceFistsState = "Idle";
			self.ValianceFistsBusy = false;
			self.ValianceFistsCooldownTimer:Reset();
			self:RemoveNumberValue("Valiance_FistsPunching");
		end
	end
	
	-- The hands are pulled towards where they should be, so that they sway and overshoot
	local delta = TimerMan.DeltaTimeSecs;
	local swinging = self.CompliSoundActorSprinting and self.ValianceFistsState == "Idle";
	-- The usual swinging would turn the fists away from where they're going
	self.ArmSwingRate = swinging and self.ValianceFistsArmSwingRate or 0;
	for i, arm in ipairs(arms) do
		local fist = self.ValianceFists[i];
		if arm and fist then
			if swinging then
				arm.HandIdleOffset = Vector(fist.idleOffset.X, fist.idleOffset.Y);
				fist.pos = Vector(arm.HandPos.X, arm.HandPos.Y);
				fist.vel = Vector(self.Vel.X, self.Vel.Y);
			else
				local target = self.Pos + Vector(guards[i].X * self.FlipFactor, guards[i].Y):RadRotate(self.RotAngle);
				local distance = SceneMan:ShortestDistance(fist.pos, target, SceneMan.SceneWrapsX);
				-- Turned around, or got moved somewhere else
				if distance.Magnitude > 60 then
					fist.pos = Vector(target.X, target.Y);
					distance = Vector();
				end
				local friction = (3 - math.min(math.max(distance.Magnitude, 1), 2)) * 7;
				if distance.Magnitude > 0 then
					fist.vel = fist.vel + Vector(distance.X, distance.Y):SetMagnitude(math.min(distance.Magnitude * 0.66, 4)) * delta * strength;
				end
				fist.vel = fist.vel + self.Vel * delta * 2 + Vector(-self.AngularVel, 0):RadRotate(self.RotAngle) * delta * 3;
				fist.vel = fist.vel / (1 + delta * friction);
				fist.pos = fist.pos + fist.vel * rte.PxTravelledPerFrame;
				fist.pos = fist.pos + SceneMan:ShortestDistance(fist.pos, target, SceneMan.SceneWrapsX) * delta * 0.3;
				
				local offset = SceneMan:ShortestDistance(self.Pos + self:RotateOffset(arm.ParentOffset), fist.pos + fist.vel * rte.PxTravelledPerFrame * 0.25, SceneMan.SceneWrapsX):RadRotate(-self.RotAngle);
				arm.HandIdleOffset = Vector(offset.X * self.FlipFactor, offset.Y);
			end
			if not (self.ValianceFistsState == "Punching" and i == self.ValianceFistsPunchingArm) then
				arm.ParentOffset = arm.ParentOffset + (fist.parentOffset + shoulder - arm.ParentOffset) * math.min(delta * shoulderSpeed, 1);
			end
		end
	end
end

return Fists;
