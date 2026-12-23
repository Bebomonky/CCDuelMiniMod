-- In matches bodies can't break, so nothing would ever be cut off. This makes an exception for the blow that kills: the head, arm or leg it hits comes off.
-- Weapons say when they've cut into somebody, see Devices/Weapons/Shared/WeaponCutOff.lua and ValianceProjectile.lua.
local CutOff = {};

-- Wounds hurt a moment after the hit. Anything later is bleeding out
local KILL_TIME = 200;

function CutOff.Create(self)
	self.ValianceCutTimer = Timer();
end

function CutOff.OnMessage(self, message, object)
	if message == "Valiance_CutHit" and self.Health > 0 then
		self.ValianceCutPartID = object.partID;
		self.ValianceCutDirection = object.direction;
		self.ValianceCutTimer:Reset();
	end
end

function CutOff.Update(self)
	if not self.ValianceCutPartID then
		return;
	end
	if self.ValianceCutTimer:IsPastSimMS(KILL_TIME) then
		self.ValianceCutPartID = nil;
	elseif self.Health <= 0 then
		for _, part in ipairs({self.Head or false, self.FGArm or false, self.BGArm or false, self.FGLeg or false, self.BGLeg or false}) do
			-- Outside of matches the usual rules do this, and they don't care whether it kills
			if part and part.UniqueID == self.ValianceCutPartID and part.MissionCritical then
				local isHead = self.Head and part.UniqueID == self.Head.UniqueID;
				part:RemoveFromParent(true, true);
				if isHead then
					part.Vel = part.Vel + Vector(3 * self.ValianceCutDirection, -7);
					part.AngularVel = -3 * self.ValianceCutDirection;
				end
				break;
			end
		end
		self.ValianceCutPartID = nil;
	end
end

return CutOff;
