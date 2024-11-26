return {
	["CaveCombat"] = {
		SceneName = "Cave Combat",
		CampaignLevel = false,
		ChallengeLevel = false,
		Preview = "HonorbeforeGlory.rte/Scenes/Maps/CaveCombat/Preview.png",
		SetupPositions = function(activity)
			local scene = SceneMan.Scene;
			local level = activity.maps["CaveCombat"];
			if level.CampaignLevel == true then
				return {
					Player = Vector(346.407, 531.673),
					CPU = Vector(2008.54, 502.12)
				};
			elseif level.ChallengeLevel == true then
				return {
					Player = Vector(346.407, 531.673),
					CPU = Vector(2008.54, 502.12)
				};
			else
				return {
					Random = {
						Vector(346.407, 531.673),
						Vector(807.36, 542.72),
						Vector(1260.34, 552.58),
						Vector(1689.54, 543.3),
						Vector(2008.54, 502.12)
					}
				};
			end
		end,
		Script = "CaveCombat/CaveCombat.lua"
	}
};