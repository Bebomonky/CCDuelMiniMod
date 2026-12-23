-- Riding, working catapults and ballistas, kicking, fighting with bare hands, climbing ledges, charging, throwing weapons, warcries, flourishes and calling things out, for players and the computer.
-- This is the only script an actor needs for them. It has to come after ValianceAHuman and ActorMovementSounds.
-- Charging is only for those with self.ValianceCanCharge = true in their stats script.

-- In the order they run. Warcries and flourishes can take over the keys of other moves. A rider's feet don't do anything else, and charging uses the same key as kicking, so it has to get to it first
local moves = {
	require("Actors/Shared/Scripts/Moves/Callouts"),
	require("Actors/Shared/Scripts/Moves/CutOff"),
	require("Actors/Shared/Scripts/Moves/Gestures"),
	require("Actors/Shared/Scripts/Moves/Crew"),
	require("Actors/Shared/Scripts/Moves/Ride"),
	require("Actors/Shared/Scripts/Moves/Charge"),
	require("Actors/Shared/Scripts/Moves/Kick"),
	require("Actors/Shared/Scripts/Moves/Fists"),
	require("Actors/Shared/Scripts/Moves/LedgeGrab"),
	require("Actors/Shared/Scripts/Moves/Throw"),
	require("Actors/Shared/Scripts/Moves/Wind")
};

local meleeAIPath = "0CompliSoundEmporium.rte/Scripts/MordhauMeleeAI.lua";
local movesAIPath = "Valiance.rte/Actors/Shared/Scripts/Moves/MovesAI.lua";

function Create(self)
	for _, move in ipairs(moves) do
		move.Create(self);
	end
end

function OnMessage(self, message, object)
	for _, move in ipairs(moves) do
		if move.OnMessage then
			move.OnMessage(self, message, object);
		end
	end
end

function ThreadedUpdate(self)
	for _, move in ipairs(moves) do
		if move.ThreadedUpdate then
			move.ThreadedUpdate(self);
		end
	end
end

function Update(self)
	-- Things can't be added safely in Create, so this is done on the first update.
	-- Our AI has to come second, to be able to change the melee AI's mind
	if not self.ValianceMovesAdded then
		self.ValianceMovesAdded = true;
		if not self:HasScript(meleeAIPath) then
			self:AddScript(meleeAIPath);
		end
		if not self:HasScript(movesAIPath) then
			self:AddScript(movesAIPath);
		end
		-- The game only erases as far as the arm's own sprite reaches, so a stretched out hand would leave pixels behind
		for _, arm in ipairs({self.FGArm or false, self.BGArm or false}) do
			if arm then
				arm:AddAttachable(CreateAttachable("Hand Eraser Valiance", "Valiance.rte"));
			end
		end
	end
	
	for _, move in ipairs(moves) do
		move.Update(self);
	end
end

function Destroy(self)
	for _, move in ipairs(moves) do
		if move.Destroy then
			move.Destroy(self);
		end
	end
end
