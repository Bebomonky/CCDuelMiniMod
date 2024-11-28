local level = {};

function level:Create(activity, data)
	self.Activity = activity;
end

function level:PlayerPositions(activity, data)
	if data.Gamemode == "campaign" then
		data.PlayerPos = Vector(346.407, 531.673);
	elseif data.Gamemode == "challenge" then
		data.PlayerPos = Vector(346.407, 531.673);
	elseif data.Gamemode == "sandbox" then
		data.PlayerPos = {
			Random = {
				Vector(346.407, 531.673),
				Vector(807.36, 542.72),
				Vector(1260.34, 552.58),
				Vector(1689.54, 543.3),
				Vector(2008.54, 502.12)
			}
		};
	end
end

function level:Update(activity)
end

return level;