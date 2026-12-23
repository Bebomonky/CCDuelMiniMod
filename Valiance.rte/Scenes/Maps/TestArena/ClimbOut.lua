-- The computer doesn't know how to get out of a ditch: go for the middle and keep jumping
local JUMP_EVERY = 45;

function Create(self)
	self.ClimbOutCounter = 0;
end

function Update(self)
	if self.Pos.Y < self:GetNumberValue("TournamentFloor") then
		self.ClimbOutCounter = 0;
		return;
	end
	local controller = self:GetController();
	local right = self.Pos.X < SceneMan.SceneWidth / 2;
	controller:SetState(Controller.MOVE_RIGHT, right);
	controller:SetState(Controller.MOVE_LEFT, not right);
	controller:SetState(Controller.BODY_PRONE, false);
	controller:SetState(Controller.BODY_JUMPSTART, self.ClimbOutCounter % JUMP_EVERY < 2);
	self.ClimbOutCounter = self.ClimbOutCounter + 1;
end
