
function DuelGamemode:HandleMessage(message, object)
end

--[[---------------------------------------------------------
	Name: IsMenu()
	Desc: return true / false if we are on the actual menu scene
------------------------------------------------------------]]
function DuelGamemode:IsMenu()
	if SceneMan.Scene.PresetName == self.menuScene then
		return true;
	end
	return false;
end

function DuelGamemode:EnableSaving(bool)
	self.AllowsUserSaving = bool
end

function DuelGamemode:Debugging()
end