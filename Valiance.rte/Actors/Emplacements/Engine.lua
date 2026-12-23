-- What everything that needs a crew has in common. The warriors' side of it is in Actors/Shared/Scripts/Moves/Crew.lua.
local Engine = {};

-- kind is how warriors know what to do with it: "Catapult" or "Ballista"
function Engine.Create(self, kind)
	self:SetStringValue("Valiance_SiegeEngine", kind);
	self.PlayerControllable = false;
	self.HUDVisible = false;
	self.LimbPushForcesAndCollisionsDisabled = true;
end

-- role is "Gunner" or "Passenger"
function Engine.GetCrew(self, role)
	local key = "Valiance_Engine" .. role;
	if not self:NumberValueExists(key) then
		return nil;
	end
	local warrior = MovableMan:FindObjectByUniqueID(self:GetNumberValue(key));
	if warrior and IsAHuman(warrior) and MovableMan:ValidMO(warrior) and warrior:GetNumberValue("Valiance_WorkingEngine") == self.UniqueID then
		return ToAHuman(warrior);
	end
	self:RemoveNumberValue(key);
	return nil;
end

-- Same as with horses: it's on the side of whoever works it, and then goes back to whoever had it.
-- Those that stand around in levels should belong to nobody (Team = -1), so that anyone can take them.
function Engine.TakeSides(self, gunner)
	if gunner and not self.EngineOwnTeam then
		self.EngineOwnTeam = self.Team;
	end
	local team = gunner and gunner.Team or self.EngineOwnTeam;
	if team and self.Team ~= team then
		MovableMan:ChangeActorTeam(self, team);
	end
	if not gunner then
		self.EngineOwnTeam = nil;
	end
end

-- People can walk past it, or it would block the way. Weapons hit it either way.
function Engine.LetPeoplePass(mo)
	mo.IgnoresActorHits = true;
	for part in mo.Attachables do
		Engine.LetPeoplePass(part);
	end
end

-- Stands back up after being pushed over
function Engine.Balance(self)
	if math.abs(self.RotAngle) > 0.6 and math.abs(self.AngularVel) < 7 then
		self.AngularVel = self.AngularVel - (self.RotAngle > 0 and 1 or -1);
	end
end

return Engine;
