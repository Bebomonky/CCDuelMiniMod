local View = require("Scripts/Modules/View");

function DuelGamemode:HandleMessage(message, object)
	if message == "InitiateGame" then
		-- Store all the actor names, items for gameplay
		self.playerActors = {};
		for i, actor in ipairs(object) do
			actor = ToAHuman(actor);
			self.playerActors[i] = {
				PresetName = actor:GetModuleAndPresetName(),
				Primary = actor.EquippedItem:GetModuleAndPresetName(),
				OffHand = actor.EquippedBGItem ~= nil and actor.EquippedBGItem:GetModuleAndPresetName() or nil
			};
		end
	end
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

--[[---------------------------------------------------------
	Name: FollowWithCamera( Player, Target, Smoothing )
	Desc: Glides the player's view towards the target, call it on every update. Smoothing is the part of the way covered each time.
		The game's own scrolling rounds its position down every frame, so when moving right or down it stops short of the target:
		around 10 pixels at 60 FPS, and more the higher the framerate. So do the gliding here, and put the view right there.
	StopCameraFollow( Player ): start from wherever the view is next time, for when something else moved it.
------------------------------------------------------------]]
function DuelGamemode:FollowWithCamera(player, target, smoothing)
	local screen = self:ScreenOfPlayer(player);
	self.CameraPos = self.CameraPos or {};
	local pos = self.CameraPos[player] or CameraMan:GetOffset(screen) + Vector(FrameMan.PlayerScreenWidth, FrameMan.PlayerScreenHeight) * 0.5;
	pos = pos + SceneMan:ShortestDistance(pos, target, SceneMan.SceneWrapsX) * smoothing;
	SceneMan:WrapPosition(pos);
	self.CameraPos[player] = pos;
	self.CameraTarget = self.CameraTarget or {};
	self.CameraTarget[player] = View.Set(screen, pos, self.CameraTarget[player]);
end

function DuelGamemode:StopCameraFollow(player)
	if self.CameraPos then
		self.CameraPos[player] = nil;
		self.CameraTarget[player] = nil;
	end
end

function DuelGamemode:EnableSaving(bool)
	self.AllowsUserSaving = bool;
end

--[[---------------------------------------------------------
	Name: HideHud( Bool )
	Desc: loops through all real players (no AI)
		and enables / disables the UI (everything)
------------------------------------------------------------]]
function DuelGamemode:HideHud(bool)
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self:PlayerActive(player) and self:PlayerHuman(player) then
			FrameMan:SetHudDisabled(bool, self:ScreenOfPlayer(player));
		end
	end
end

--[[---------------------------------------------------------
	Name: FakeBanner( Player, Color, Timer, Text, Direction )
	Desc: Draws a regular banner as usual, but acts exactly the way
		when you fail or win an activity thus called FakeBanner
------------------------------------------------------------]]
function DuelGamemode:FakeBanner(player, color, timer, text, direction)
	if timer:IsPastSimMS(string.len(text) * 1000) then
		self:GetBanner(GUIBanner[color], player):ShowText(text, direction, 1000,
		Vector(FrameMan.PlayerScreenWidth, FrameMan.PlayerScreenHeight), 0.5, 1500, 400);
		timer:Reset();
	end
end

--[[---------------------------------------------------------
	Name: ResetFakeBanner()
	Desc: Creates banner Timer for the first time and creates a Timer
		when it already exists it will just reset the Timer
------------------------------------------------------------]]
function DuelGamemode:ResetFakeBanner()
	if not self.bannerTimer then
		self.bannerTimer = {};
		for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
			if self:PlayerActive(player) and self:PlayerHuman(player) then
				self.bannerTimer[player] = {
					Win = Timer(),
					Fail = Timer()
				};
			end
		end
		return;
	end
	for player = Activity.PLAYER_1, Activity.MAXPLAYERCOUNT - 1 do
		if self:PlayerActive(player) and self:PlayerHuman(player) then
			self.bannerTimer[player].Win:Reset();
			self.bannerTimer[player].Fail:Reset();
		end
	end
end

function DuelGamemode:Debugging()
end