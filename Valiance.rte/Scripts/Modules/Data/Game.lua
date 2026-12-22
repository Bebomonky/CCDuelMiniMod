local game = {};

function game:Initialize(activity)
	-- System Settings
	self.Settings = {
		-- Skips the run after "To battle!" and the look around the map before a match
		SkipCutscenes = false
	};

	--Save Information
	self.SaveFile = {
		Levels = {
			cave_combat = false
		},
		Warriors = {

		},
		Primary = {
			warhammer = {
				cave_combat = false
			},
		},
		OffHand = {

		}
	};

	--Save Current Data apart from actual saving
	self.Cache = {
	};
end

return game;