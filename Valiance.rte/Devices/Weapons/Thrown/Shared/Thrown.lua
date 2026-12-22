-- Shared by the throwing knife, throwing axe and javelin.
-- The weapon's own Stats script runs before this one and sets all the values used here.
local Flight = require("Devices/Weapons/Shared/ValianceFlight");

function Create(self)
	Flight.Create(self);
	self.PrepTimer = Timer();
	self.Preparing = false;
	self.PlayBounce = true;
end

function OnAttach(self, newParent)
	Flight.PickUp(self);
	self.Preparing = false;
	self.PlayBounce = true;
	self.HUDVisible = true;
	self:Deactivate();
	self.EquipSound:Play(self.Pos);
end

function OnDetach(self)
	self.State = self:IsActivated() and "Thrown" or "Loose";
	self.InheritedRotAngleOffset = 0;
	self.StateTimer:Reset();
end

function Update(self)
	if self.State == "Held" then
		local parent = self:GetRootParent();
		parent = IsAHuman(parent) and ToAHuman(parent) or nil;
		if not parent then
			return;
		end
		
		-- The engine never lets go of the trigger for thrown things. Do it here, or just dropping one later would count as a throw.
		-- The actual throw happens right after the trigger is released, so leave it a moment.
		if not self:IsActivated() or parent:GetController():IsState(Controller.WEAPON_FIRE) then
			self.StateTimer:Reset();
		elseif self.StateTimer:IsPastSimMS(100) then
			self:Deactivate();
		end
		
		-- Carried upright, and brought level to throw
		if self.CarryAngle then
			if not self:IsActivated() then
				self.PrepTimer:Reset();
			end
			local factor = math.min(self.PrepTimer.ElapsedSimTimeMS / 500, 1);
			local level = 0;
			local arm = self:GetParent();
			if arm and IsArm(arm) then
				level = (parent:GetAimAngle(false) * self.FlipFactor + parent.RotAngle - arm.RotAngle) * self.FlipFactor;
				level = (level + math.pi) % (math.pi * 2) - math.pi;
			end
			self.InheritedRotAngleOffset = self.CarryAngle * (1 - factor) + level * factor;
		end
		
	else
		Flight.Update(self);
	end
end

function OnCollideWithTerrain(self, terrainID)
	-- A glancing hit on the ground while flying only slows it down, and Update decides whether it's still fast enough to be dangerous
	if self.State == "Loose" and self.PlayBounce and self.Vel.Magnitude > 5 then
		self.PlayBounce = false;
		self.BounceSound:Play(self.Pos);
	end
end

function Destroy(self)
	if self.FlySound then
		self.FlySound:Stop();
	end
end
