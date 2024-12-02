local level = {};

--[[---------------------------------------------------------
	Name: Create( Data )
	Desc: This runs when the gameplay is created and has fully been created
		the function will have all the latest information when created
	Updates: Once
------------------------------------------------------------]]
function level:Create(data)
	self.Activity = activity;

	if data.Gamemode == "campaign" or data.Gamemode == "challenge" then
		self.CPUSpawned = {};
		for preset, enemyTable in pairs(data.Map.Enemies) do
			for i = 1, #enemyTable do
				local info = enemyTable[i];
				data:CreateCPU(preset,
				info[1], -- pos
				info[2], -- isHFlipped
				info[3], -- skill
				info[4], -- primary
				info[5]); -- offHand
				self.CPUSpawned[i] = false;
			end
		end
	end

	self.SpawnTimer = Timer();
end

--[[---------------------------------------------------------
	Name: PlayerSpawns( Data )
	Desc: The process of creating players before level function runs
	Updates: Once
------------------------------------------------------------]]
function level:PlayerSpawns(data)
	if data.Gamemode == "campaign" or data.Gamemode == "challenge" then
		data.Spawns = {
			Pos = Vector(346.407, 531.673),
			DistanceBetweenPlayers = 25
		};
	elseif data.Gamemode == "sandbox" then
		data.Spawns = {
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

--[[---------------------------------------------------------
	Name: OnRoundSetup( Data )
	Desc: Apply any extra functionality during the setup phase
	Updates: Constantly
------------------------------------------------------------]]
function level:OnRoundSetup(data)
	if data.Gamemode == "campaign" or data.Gamemode == "challenge" then
		if data.IntroStage == 2 then
			if not self.CPUSpawned[1] then
				data:SpawnCPU(1);
				self.CPUSpawned[1] = true;
			end
		end
	end
end

--[[---------------------------------------------------------
	Name: OnRoundStart( Data )
	Desc: Apply any extra functionality after the setup phase
	Updates: Once
------------------------------------------------------------]]
function level:OnRoundStart(data)
	print("LEVEL ROUND START")
end

--[[---------------------------------------------------------
	Name: OnVictory( Data )
	Desc: Apply any extra functionality during the victory phase
	Updates: Once
------------------------------------------------------------]]
function level:OnVictory(data)
	print("LEVEL VICTORY!")
end

--[[---------------------------------------------------------
	Name: Update( Data )
	Desc: Apply any extra functionality while the gameplay is running
		the function will have all the latest information while updating
	Updates: Once
------------------------------------------------------------]]
function level:Update(data)
end

--[[---------------------------------------------------------
	Name: OnEnd( Data )
	Desc: Apply any extra functionality during the end phase
	Updates: Once
------------------------------------------------------------]]
function level:OnEnd(data)

end

return level;