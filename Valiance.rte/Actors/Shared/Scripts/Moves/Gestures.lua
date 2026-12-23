-- Warcries and flourishes. With mouse and keyboard they have keys of their own: C and Z. There are only four hotkeys for mods, and all of them
-- are taken, so everyone else holds crouch and presses the primary actor hotkey for a warcry (up on the d-pad), or the auxiliary one for
-- a flourish (left on the d-pad).
-- Friends nearby join in on a warcry, unless they're busy fighting. The computer doesn't start any, but it does flourish, see MovesAI.lua.
-- This only decides when it can be done. The movements are in Devices/Weapons/Shared/WeaponGestures.lua, and warriors holding anything
-- without that script just shout.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");
local Gestures = {};

-- Where they are on the keyboard, whatever the language. The game's settings don't know about these.
local WARCRY_KEY, FLOURISH_KEY = Scancode.C, Scancode.Z;

local HEARING_RANGE = 200;
-- In percent
local JOIN_CHANCE = 85;
-- An enemy this close is a fight
local FIGHTING_RANGE = 150;

function Gestures.Create(self)
	self.ValianceWarcryInput = false;
	self.ValianceFlourishInput = false;
	self.ValianceFlourishHeld = false;
	self.ValianceWarcryJoinTimer = Timer();
end

-- Riding ignores crouching, and kicking and throwing can use the same hotkeys, so this has to get to all of them first
function Gestures.ThreadedUpdate(self)
	if not self:IsPlayerControlled() then
		self.ValianceFlourishHeld = false;
		return;
	end
	local controller = self:GetController();
	local player = controller.Player;
	if player >= 0 and UInputMan:GetInputDevice(player) == InputDevice.DEVICE_MOUSE_KEYB then
		self.ValianceWarcryInput = self.ValianceWarcryInput or UInputMan:ScancodePressed(WARCRY_KEY, player);
		self.ValianceFlourishInput = self.ValianceFlourishInput or UInputMan:ScancodePressed(FLOURISH_KEY, player);
		self.ValianceFlourishHeld = UInputMan:ScancodeHeld(FLOURISH_KEY, player);
		return;
	end
	self.ValianceFlourishHeld = controller:IsState(Controller.ACTOR_AUXILIARY_HOTKEY);
	-- For scripts, BODY_CROUCH means lying down. This is the real crouch
	if controller:IsState(Controller.BODY_WALKCROUCH) then
		if controller:IsState(Controller.ACTOR_PRIMARY_HOTKEYSTART) then
			self.ValianceWarcryInput = true;
			controller:SetState(Controller.ACTOR_PRIMARY_HOTKEYSTART, false);
		end
		if controller:IsState(Controller.ACTOR_AUXILIARY_HOTKEYSTART) then
			self.ValianceFlourishInput = true;
			controller:SetState(Controller.ACTOR_AUXILIARY_HOTKEYSTART, false);
		end
	end
end

local function moveWeapon(self, gesture)
	if self.EquippedItem and not self.ValianceKicking and not self.ValianceCharging and not self.ValianceLedgeGrabbing then
		self.EquippedItem:SetNumberValue(gesture, 1);
	end
end

local function isShouting(self)
	return self.ValianceAHumanVoiceSound ~= nil and self.ValianceAHumanVoiceSound:IsBeingPlayed() and self.ValianceAHumanLastVoicePriority >= 5;
end

local function shout(self)
	self:SendMessage("Valiance_Warcry");
	moveWeapon(self, "Valiance_WarcryInput");
end

local function canSee(self, pos)
	return SceneMan:CastStrengthSumRay(self.Pos, pos, 0, rte.grassID) < 400;
end

local function callFriends(self)
	for actor in MovableMan.Actors do
		if actor.Team == self.Team and actor.UniqueID ~= self.UniqueID and actor.Health > 0 and IsAHuman(actor)
		and SceneMan:ShortestDistance(self.Pos, actor.Pos, SceneMan.SceneWrapsX).Magnitude < HEARING_RANGE and math.random(1, 100) <= JOIN_CHANCE then
			local head = ToAHuman(actor).Head;
			if canSee(self, actor.Pos) or (head and canSee(self, head.Pos)) then
				actor:SendMessage("Valiance_JoinWarcry");
			end
		end
	end
end

local function isFighting(self)
	local target = self.AI and self.AI.Target;
	return Shared.IsSwinging(self) or (target ~= nil and MovableMan:ValidMO(target)
		and SceneMan:ShortestDistance(self.Pos, target.Pos, SceneMan.SceneWrapsX).Magnitude < FIGHTING_RANGE);
end

function Gestures.OnMessage(self, message)
	if message == "Valiance_JoinWarcry" and not self:IsPlayerControlled() and not self.ValianceWarcryJoinDelay then
		-- Nobody shouts at exactly the same time
		self.ValianceWarcryJoinDelay = RangeRand(100, 500);
		self.ValianceWarcryJoinTimer:Reset();
	end
end

function Gestures.Update(self)
	local warcry, flourish = self.ValianceWarcryInput, self.ValianceFlourishInput;
	self.ValianceWarcryInput = false;
	self.ValianceFlourishInput = false;
	local joins = self.ValianceWarcryJoinDelay ~= nil and self.ValianceWarcryJoinTimer:IsPastSimMS(self.ValianceWarcryJoinDelay);
	if joins then
		self.ValianceWarcryJoinDelay = nil;
	end
	if self.Status ~= Actor.STABLE or self.Health <= 0 then
		return;
	end
	
	-- Won, see Callouts.lua
	if self.ValianceRaiseWeapon then
		self.ValianceRaiseWeapon = false;
		moveWeapon(self, "Valiance_WarcryInput");
	end
	
	if warcry and not isShouting(self) then
		shout(self);
		callFriends(self);
	elseif joins and not isShouting(self) and not isFighting(self) then
		shout(self);
	elseif flourish then
		moveWeapon(self, "Valiance_FlourishInput");
	end
	
	-- A flail can be twirled for as long as the key is held
	if self.EquippedItem then
		if self.ValianceFlourishHeld then
			self.EquippedItem:SetNumberValue("Valiance_FlourishHeld", 1);
		else
			self.EquippedItem:RemoveNumberValue("Valiance_FlourishHeld");
		end
	end
end

return Gestures;
