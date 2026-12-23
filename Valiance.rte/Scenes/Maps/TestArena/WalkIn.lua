-- Walks a fighter into the ground and lets nothing else move them on the way
function Update(self)
	local controller = self:GetController();
	local distance = self:GetNumberValue("TournamentWalkTo") - self.Pos.X;
	for _, state in ipairs({Controller.WEAPON_FIRE, Controller.MOVE_LEFT, Controller.MOVE_RIGHT, Controller.BODY_JUMPSTART, Controller.BODY_JUMP, Controller.MOVE_FAST}) do
		controller:SetState(state, false);
	end
	if math.abs(distance) > 10 then
		controller:SetState(distance > 0 and Controller.MOVE_RIGHT or Controller.MOVE_LEFT, true);
	end
end
