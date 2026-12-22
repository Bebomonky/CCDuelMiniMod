-- Puts a player's view exactly where it should be, for cameras that do their own gliding.
local View = {};

-- Moves the middle of the screen to the target right away. Call it once on every update, with what it returned the last time.
-- Telling the game to scroll there isn't enough, however fast: it doesn't scroll in the first picture it draws after an update.
-- So everything that moved would jump ahead for a moment and then back, 60 times a second, which looks like a blur.
function View.Set(screen, target, lastTarget)
	local wrapsX = SceneMan.SceneWrapsX;
	-- The game has already set its own target. If this one were on the other side of where the map loops around,
	-- it would think the view had gone all the way around the map, and move the sky along with it.
	local gameTarget = CameraMan:GetScrollTarget(screen);
	target = gameTarget + SceneMan:ShortestDistance(gameTarget, target, wrapsX);
	target = Vector(math.floor(target.X), math.floor(target.Y));
	CameraMan:SetScrollTarget(target, 1000, screen);
	
	local offset = target - Vector(FrameMan.PlayerScreenWidth, FrameMan.PlayerScreenHeight) * 0.5 - CameraMan:GetScreenOcclusion(screen) * 0.5;
	-- When the target did go past that place, the game is about to move the view by a whole map to make up for it
	if wrapsX and lastTarget and math.abs(gameTarget.X - lastTarget.X) > SceneMan.SceneWidth * 0.5 then
		offset.X = offset.X + SceneMan.SceneWidth * (target.X < SceneMan.SceneWidth * 0.5 and 1 or -1);
	end
	CameraMan:SetOffset(offset, screen);
	return target;
end

return View;
