-- What's left of a catapult or a ballista tumbles, instead of staying upright.
local function tumble(self)
	self.AngularVel = RangeRand(3, 8) * (math.random() < 0.5 and -1 or 1);
end

function Create(self)
	if not self:IsAttached() then
		tumble(self);
	end
end

function OnDetach(self)
	tumble(self);
end
