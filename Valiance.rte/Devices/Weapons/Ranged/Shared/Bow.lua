-- Shared by every bow. Hold fire to draw, let go to shoot: the longer the draw, the faster the arrow.
-- The weapon's own Stats script runs before this one and sets all the values used here.

function Create(self)
	self.ChargeTimer = Timer();
	self.Charging = false;
	self.AICharging = false;
	
	self.NormalChargeTime = self.ChargeTime;
	self.NormalDrawSound = self.DrawSound;
	
	self.OriginalStanceOffset = Vector(math.abs(self.StanceOffset.X), self.StanceOffset.Y);
	self.ChargingStanceOffset = Vector(math.abs(self.SharpStanceOffset.X), self.SharpStanceOffset.Y);
	self.OriginalJointOffset = Vector(self.JointOffset.X, self.JointOffset.Y);
end

function OnAttach(self, newParent)
	self.Charging = false;
	self.AICharging = false;
	self.EquipSound:Play(self.Pos);
end

function OnDetach(self)
	self.Charging = false;
	self.AICharging = false;
	self.DrawSound:Stop();
	self.Frame = 0;
	self.JointOffset = self.OriginalJointOffset;
end

local function shootArrow(self, parent, charge)
	local arrow = CreateMOSRotating(self.ArrowName, "Valiance.rte");
	arrow.Pos = self.MuzzlePos;
	arrow.Vel = self.Vel;
	arrow.HFlipped = self.HFlipped;
	arrow.RotAngle = self.RotAngle;
	arrow:SetNumberValue("Valiance_ArrowSpeed", (self.ArrowVelocityMin + (self.ArrowVelocityMax - self.ArrowVelocityMin) * charge) * RangeRand(0.95, 1.05));
	arrow.Team = parent.Team;
	arrow.IgnoresTeamHits = true;
	MovableMan:AddParticle(arrow);
	
	self.FireSound2.Pitch = math.min(1.3, 2 - charge);
	self.FireSound2.Volume = math.max(charge, 0.75);
	self.FireSound2:Play(self.Pos);
	self.DrawSound:Stop();
	
	self.Magazine.RoundCount = 0;
	self:Reload();
end

function Update(self)
	-- We do all the shooting ourselves, so never let the engine fire the placeholder round.
	local trigger = self:IsActivated();
	self:Deactivate();
	
	local parent = self:GetRootParent();
	parent = IsAHuman(parent) and ToAHuman(parent) or nil;
	
	local charge = 0;
	local stance = Vector(self.OriginalStanceOffset.X, self.OriginalStanceOffset.Y);
	
	if not parent or self:IsReloading() or not self.Magazine then
		self.Charging = false;
		self.AICharging = false;
		self.Frame = 0;
		self.JointOffset = self.OriginalJointOffset;
		stance = Vector(10, 4);
	else
		-- The AI only taps the trigger. Keep drawing for it until the bow is at full draw.
		if parent:IsPlayerControlled() then
			self.AICharging = false;
		else
			if trigger then
				self.AICharging = true;
			end
			trigger = self.AICharging and not (self.Charging and self.ChargeTimer:IsPastSimMS(self.ChargeTime));
			self.AICharging = trigger;
		end
		
		local release = false;
		if trigger and not self.Charging then
			self.Charging = true;
			self.ChargeTimer:Reset();
			local quick = parent:IsInGroup("Quick Bow Draw");
			self.ChargeTime = quick and self.QuickChargeTime or self.NormalChargeTime;
			self.DrawSound = quick and self.QuickDrawSound or self.NormalDrawSound;
			self.DrawSound:Play(self.Pos);
		elseif not trigger and self.Charging then
			release = true;
		end
		
		if self.Charging then
			charge = math.min(self.ChargeTimer.ElapsedSimTimeMS / self.ChargeTime, 1);
			
			-- Arms get tired: start shaking after a while, and let the arrow go when it's too much.
			local shake = (self.ChargeTimer.ElapsedSimTimeMS - self.ChargeTime * self.ShakeStart) / self.ChargeTime * 3;
			if shake > 0 then
				self.RotAngle = self.RotAngle + math.rad(RangeRand(-shake, shake) * self.ShakeStrength);
				release = release or shake > self.ShakeLimit;
			end
			
			-- Pull back closer to the body at extreme angles
			local angle = math.abs(parent:GetAimAngle(false));
			stance = angle > 0.85 and Vector((1 - charge) * 5 - 1, self.ChargingStanceOffset.Y) or Vector((2 - charge) * 5 + 2, self.ChargingStanceOffset.Y);
		else
			stance = Vector(5, self.OriginalStanceOffset.Y);
		end
		
		if release then
			self.Charging = false;
			self.AICharging = false;
			if charge > 0.25 then
				shootArrow(self, parent, charge);
			else
				-- Barely drawn: just ease the string back
				self.DrawSound:FadeOut(50);
			end
			charge = 0;
		end
		
		-- The drawing hand holds the string, so the bow itself moves around it
		self.Frame = math.floor(charge * 2 + 0.5);
		if self.Magazine then
			self.Magazine.JointOffset = Vector(charge * 8 - 5, self.Magazine.JointOffset.Y);
			local target = Vector(self.Magazine.JointOffset.X * -0.5 - 6, self.Magazine.JointOffset.Y);
			local speed = TimerMan.DeltaTimeSecs * 15;
			self.JointOffset = (self.JointOffset + target * speed) / (1 + speed);
		end
	end
	
	self.StanceOffset = stance;
	self.SharpStanceOffset = stance + Vector(1, -2);
	
	-- String
	local stringX = -self.StringX - self.Frame;
	local top = self.Pos + self:RotateOffset(Vector(stringX, -self.StringHeight));
	local bottom = self.Pos + self:RotateOffset(Vector(stringX, self.StringHeight));
	if self.Magazine and parent then
		local nock = self.Magazine.Pos + self.Magazine:RotateOffset(Vector(-6, 0));
		PrimitiveMan:DrawLinePrimitive(top, nock, 168);
		PrimitiveMan:DrawLinePrimitive(bottom, nock, 168);
	else
		PrimitiveMan:DrawLinePrimitive(top, bottom, 168);
	end
end
