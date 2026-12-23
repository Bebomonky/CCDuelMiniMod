-- Working a catapult: the Pick Up key takes hold of it, or climbs into its spoon if somebody already has, and lets go again.
-- The catapult does everything else, see Actors/Emplacements/Catapult. This passes on what its crew wants it to do.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");
local Launch = require("Actors/Emplacements/Catapult/Launch");
local Crew = {};

local REACH = 35;
-- Where the gunner stands
local GUNNER_X = -48;
-- How far above the ground the middle of a standing warrior is
local STANDING_HEIGHT = 19;
-- How close enemies can get before the computer would rather fight them
local DANGER = 140;

local loads = {"Large Rock", "Rock Cluster", "Fire Barrel", "Nothing"};
local aiScripts = {
	"Base.rte/AI/HumanAI.lua",
	"0CompliSoundEmporium.rte/Scripts/MordhauMeleeAI.lua",
	"Valiance.rte/Actors/Shared/Scripts/Moves/MovesAI.lua"
};
-- Everything that would move them, or make them do something else
local blockedStates = {Controller.MOVE_LEFT, Controller.MOVE_RIGHT, Controller.MOVE_UP, Controller.MOVE_DOWN, Controller.MOVE_FAST, Controller.BODY_JUMP, Controller.BODY_JUMPSTART,
	Controller.BODY_CROUCH, Controller.BODY_WALKCROUCH, Controller.BODY_PRONE, Controller.WEAPON_FIRE, Controller.WEAPON_RELOAD, Controller.WEAPON_RELOADHELD, Controller.WEAPON_DROP,
	Controller.WEAPON_CHANGE_NEXT, Controller.WEAPON_CHANGE_PREV, Controller.WEAPON_PRIMARY_HOTKEY, Controller.WEAPON_AUXILIARY_HOTKEY, Controller.WEAPON_PRIMARY_HOTKEYSTART,
	Controller.WEAPON_AUXILIARY_HOTKEYSTART, Controller.ACTOR_PRIMARY_HOTKEY, Controller.ACTOR_AUXILIARY_HOTKEY, Controller.ACTOR_PRIMARY_HOTKEYSTART, Controller.ACTOR_AUXILIARY_HOTKEYSTART};

function Crew.Create(self)
	-- "Gunner", "Passenger" or false
	self.ValianceCrewing = false;
	self.ValianceCrewInput = false;
	self.ValianceCrewInReach = false;
	self.ValianceCrewSearchTimer = Timer();
	-- Whether they're standing in the middle of a catapult without using it
	self.ValianceInsideCatapult = false;
	self.ValianceInsideCatapultTimer = Timer();
	self.ValianceCrewSearchDelay = 250;
	self.ValianceCrewHintTimer = Timer();
	-- For the computer
	self.ValianceCrewThinkTimer = Timer();
	self.ValianceCrewThinkDelay = 500;
end

local function getCatapult(self)
	local catapult = MovableMan:FindObjectByUniqueID(self:GetNumberValue("Valiance_WorkingCatapult"));
	if catapult and IsACrab(catapult) and MovableMan:ValidMO(catapult) then
		return ToACrab(catapult);
	end
	return nil;
end

local function setFlag(self, name, value)
	if value then
		self:SetNumberValue(name, 1);
	else
		self:RemoveNumberValue(name);
	end
end

local function getClosestEnemyDistance(self, pos)
	local closest = math.huge;
	for actor in MovableMan.Actors do
		if actor.Team ~= self.Team and actor.Team ~= Activity.NOTEAM and actor.Health > 0 then
			closest = math.min(closest, SceneMan:ShortestDistance(pos, actor.Pos, SceneMan.SceneWrapsX).Magnitude);
		end
	end
	return closest;
end

local function isFriendAround(self, pos)
	for actor in MovableMan.Actors do
		if actor.Team == self.Team and actor.Health > 0 and SceneMan:ShortestDistance(pos, actor.Pos, SceneMan.SceneWrapsX):MagnitudeIsLessThan(150) then
			return true;
		end
	end
	return false;
end

-- Returns how far to draw the arm to hit the closest enemy in front that it can reach
local function findShot(self, catapult)
	local best, bestDistance = nil, math.huge;
	local from = catapult.Pos + Vector(20 * catapult.FlipFactor, -10 - Launch.SpoonHeight);
	for actor in MovableMan.Actors do
		if actor.Team ~= self.Team and actor.Team ~= Activity.NOTEAM and actor.Health > 0 then
			local offset = SceneMan:ShortestDistance(from, actor.Pos, SceneMan.SceneWrapsX);
			local distance = offset.X * catapult.FlipFactor;
			if distance > 0 and distance < bestDistance then
				local draw, time = Launch.FindDraw(distance, offset.Y);
				if draw then
					-- Where they'll be by then
					draw = Launch.FindDraw(distance + actor.Vel.X * catapult.FlipFactor * time * GetPPM(), offset.Y) or draw;
					if not isFriendAround(self, actor.Pos) then
						best, bestDistance = draw, distance;
					end
				end
			end
		end
	end
	return best;
end

-- The computer only draws and shoots. It gets on and off in Update
local function think(self, catapult)
	if self.ValianceCrewing ~= "Gunner" or self.AIMode ~= Actor.AIMODE_SENTRY or catapult:GetStringValue("Valiance_CatapultState") ~= "Ready" or catapult:NumberValueExists("Valiance_CatapultPassenger") then
		self.ValianceCrewShot = nil;
		return false, false;
	end
	if self.ValianceCrewThinkTimer:IsPastSimMS(self.ValianceCrewThinkDelay) then
		self.ValianceCrewThinkTimer:Reset();
		self.ValianceCrewShot = findShot(self, catapult);
		-- Nobody's perfect
		if self.ValianceCrewShot then
			self.ValianceCrewShot = math.min(self.ValianceCrewShot + RangeRand(-0.03, 0.03), 1);
		end
	end
	if not self.ValianceCrewShot then
		return false, false;
	end
	local drawn = catapult:GetNumberValue("Valiance_CatapultDrawn");
	return drawn >= self.ValianceCrewShot, drawn < self.ValianceCrewShot;
end

-- Also follows the catapult if it gets pushed
local function walkToPlace(self, catapult, controller)
	local distance = SceneMan:ShortestDistance(self.Pos, catapult.Pos + Vector(GUNNER_X * catapult.FlipFactor, 0), SceneMan.SceneWrapsX).X;
	if math.abs(distance) > 6 then
		self.ValianceCrewWalking = true;
	elseif math.abs(distance) < 3 then
		self.ValianceCrewWalking = false;
	end
	if self.ValianceCrewWalking then
		-- Whoever doesn't aim anywhere would turn around to walk back
		if controller.AnalogAim:MagnitudeIsLessThan(0.1) then
			controller.AnalogAim = Vector(catapult.FlipFactor, 0);
		end
		controller:SetState(distance > 0 and Controller.MOVE_RIGHT or Controller.MOVE_LEFT, true);
	end
end

function Crew.ThreadedUpdate(self)
	local controller = self:GetController();
	if controller:IsState(Controller.WEAPON_PICKUP) and (self.ValianceCrewing or self.ValianceCrewInReach and not self.ItemInReach) then
		self.ValianceCrewInput = true;
		controller:SetState(Controller.WEAPON_PICKUP, false);
	end
	local catapult = self.ValianceCrewing and getCatapult(self);
	if not catapult then
		return;
	end
	
	local fire, draw;
	if self:IsPlayerControlled() then
		local held = controller:IsState(Controller.WEAPON_FIRE) or controller:IsState(Controller.PIE_MENU_ACTIVE);
		-- Has to be pressed again for every shot
		fire = held and not self.ValianceCrewFireHeld and not controller:IsState(Controller.PIE_MENU_ACTIVE);
		self.ValianceCrewFireHeld = held;
		draw = controller:IsState(Controller.WEAPON_RELOADHELD) or controller:IsState(Controller.WEAPON_RELOAD);
	else
		self.ValianceCrewFireHeld = true;
		fire, draw = think(self, catapult);
	end
	setFlag(self, "Valiance_CatapultFire", fire);
	setFlag(self, "Valiance_CatapultDraw", draw);
	
	Shared.AimForward(controller, catapult.FlipFactor);
	for _, state in ipairs(blockedStates) do
		controller:SetState(state, false);
	end
	if self.ValianceCrewing == "Gunner" then
		walkToPlace(self, catapult, controller);
	end
end

local function isUsable(self, catapult)
	return catapult.Health > 0 and math.abs(catapult.RotAngle) < 0.8 and math.abs(catapult.AngularVel) < 7;
end

-- Returns the catapult and what there is to do on it, or nil
local function findCatapult(self)
	for actor in MovableMan.Actors do
		if actor:NumberValueExists("Valiance_Catapult") and (actor.Team == self.Team or actor.Team == Activity.NOTEAM) and isUsable(self, actor) then
			local back = actor.Pos + Vector(-50 * actor.FlipFactor, 0);
			if SceneMan:ShortestDistance(self.Pos, back, SceneMan.SceneWrapsX):MagnitudeIsLessThan(REACH) then
				if not actor:NumberValueExists("Valiance_CatapultGunner") then
					return ToACrab(actor), "Gunner";
				elseif not actor:NumberValueExists("Valiance_CatapultPassenger") then
					local state = actor:GetStringValue("Valiance_CatapultState");
					if state ~= "Firing" and state ~= "Releasing" then
						return ToACrab(actor), "Passenger";
					end
				end
			end
		end
	end
	return nil;
end

-- Puts what they're holding away. The computer would only take it out again, so its thinking is done here instead
local function freeHands(self)
	local item = self.EquippedItem;
	self.ValianceCrewItem = item and item.PresetName or nil;
	self:UnequipArms();
	self.ValianceCrewAIScripts = {};
	for _, path in ipairs(aiScripts) do
		if self:HasScript(path) and self:ScriptEnabled(path) then
			self:DisableScript(path);
			table.insert(self.ValianceCrewAIScripts, path);
		end
	end
	self.ValianceCrewArms = {};
	for i, arm in ipairs({self.FGArm or false, self.BGArm or false}) do
		if arm then
			self.ValianceCrewArms[i] = arm.MoveSpeed;
			arm.MoveSpeed = 0;
		end
	end
end

local function takeItemsBack(self)
	for i, arm in ipairs({self.FGArm or false, self.BGArm or false}) do
		if arm and self.ValianceCrewArms[i] then
			arm.MoveSpeed = self.ValianceCrewArms[i];
		end
	end
	for _, path in ipairs(self.ValianceCrewAIScripts) do
		self:EnableScript(path);
	end
	if self.Health > 0 then
		if self.ValianceCrewItem then
			self:EquipNamedDevice(self.ValianceCrewItem, true);
		end
		self:EquipShieldInBGArm();
	end
end

local function getOn(self, catapult, role)
	self.ValianceCrewing = role;
	self.ValianceCrewFireHeld = true;
	self.ValianceCrewShot = nil;
	self.ValianceCrewWalking = false;
	self.ValianceCrewHintTimer:Reset();
	self:SetNumberValue("Valiance_WorkingCatapult", catapult.UniqueID);
	catapult:SetNumberValue("Valiance_Catapult" .. role, self.UniqueID);
	freeHands(self);
	-- The catapult is on their team now. Without this their feet would take its beam and wheels for the ground, and they'd sink
	self.ValianceCrewIgnoredTeamHits = self.IgnoresTeamHits;
	self.IgnoresTeamHits = true;
	if role == "Gunner" then
		for _, load in ipairs(loads) do
			self.PieMenu:AddPieSlice(CreatePieSlice("Load " .. load .. " Valiance Catapult", "Valiance.rte"), self, true);
		end
	else
		self.LimbPushForcesAndCollisionsDisabled = true;
	end
end

local function getOff(self, catapult, launched)
	local role = self.ValianceCrewing;
	self.ValianceCrewing = false;
	self.IgnoresTeamHits = self.ValianceCrewIgnoredTeamHits;
	for _, name in ipairs({"Valiance_WorkingCatapult", "Valiance_CatapultFire", "Valiance_CatapultDraw", "Valiance_Launched"}) do
		self:RemoveNumberValue(name);
	end
	self:RemoveStringValue("Valiance_CatapultLoad");
	if catapult then
		catapult:RemoveNumberValue("Valiance_Catapult" .. role);
	end
	if role == "Gunner" then
		for _, load in ipairs(loads) do
			self.PieMenu:RemovePieSlicesByPresetName("Load " .. load .. " Valiance Catapult");
		end
	else
		self.LimbPushForcesAndCollisionsDisabled = false;
	end
	takeItemsBack(self);
	if launched then
		self:SendMessage("Valiance_Warcry");
	end
end

-- On the roller at the back, going around with it while there's something to turn
local function poseHands(self, catapult)
	local state = catapult:GetStringValue("Valiance_CatapultState");
	local working = state == "Winding" or self:NumberValueExists("Valiance_CatapultDraw");
	for i, arm in ipairs({self.FGArm or false, self.BGArm or false}) do
		if arm then
			local grip = catapult.Pos + Vector((-42 + i * 3) * catapult.FlipFactor, -9):RadRotate(catapult.RotAngle);
			if self.ValianceCrewing == "Passenger" then
				-- Hold on tight
				grip = self.Pos + Vector((8 + i * 2) * self.FlipFactor, 6):RadRotate(self.RotAngle);
			elseif working then
				grip = grip + Vector(3, 0):RadRotate(self.Age * 0.012 + i * math.pi);
			end
			local offset = SceneMan:ShortestDistance(arm.JointPos, grip, SceneMan.SceneWrapsX);
			offset:CapMagnitude(arm.MaxLength);
			arm.HandPos = arm.JointPos + offset;
			arm.RotAngle = offset.AbsRadAngle + (self.HFlipped and math.pi or 0);
		end
	end
end

local function drawText(self, line, text)
	PrimitiveMan:DrawTextPrimitive(ActivityMan:GetActivity():ScreenOfPlayer(self:GetController().Player), self.AboveHUDPos + Vector(0, -12 - 10 * line), text, true, 1);
end

local function updateCrewing(self, input)
	local catapult = getCatapult(self);
	local launched = self:NumberValueExists("Valiance_Launched");
	local leave = input or launched or not catapult or not isUsable(self, catapult) or self.Health <= 0 or self.Status ~= Actor.STABLE;
	if not leave and not self:IsPlayerControlled() and self.ValianceCrewing == "Gunner" and self.ValianceCrewSearchTimer:IsPastSimMS(self.ValianceCrewSearchDelay) then
		self.ValianceCrewSearchTimer:Reset();
		leave = getClosestEnemyDistance(self, self.Pos) < DANGER;
	end
	if leave then
		getOff(self, catapult, launched);
		return;
	end
	poseHands(self, catapult);
	if self:IsPlayerControlled() and not self.ValianceCrewHintTimer:IsPastSimMS(6000) then
		if self.ValianceCrewing == "Gunner" then
			drawText(self, 1, "Attack: launch   Block (hold): draw further");
			drawText(self, 0, "Pie menu: what to load   Pick Up: leave");
		else
			drawText(self, 1, "Attack: launch yourself");
			drawText(self, 0, "Block (hold): draw further   Pick Up: leave");
		end
	end
end

-- The game takes a catapult's beam and wheels for the ground when it looks for a place to put a foot, so those inside one would sink and get stuck.
-- Whoever works it is on its team, which is enough to prevent that. Everybody else gets held up here.
local function holdUp(self)
	if self.ValianceInsideCatapultTimer:IsPastSimMS(250) then
		self.ValianceInsideCatapultTimer:Reset();
		self.ValianceInsideCatapult = false;
		for actor in MovableMan.Actors do
			if actor:NumberValueExists("Valiance_Catapult") and SceneMan:ShortestDistance(self.Pos, actor.Pos, SceneMan.SceneWrapsX):MagnitudeIsLessThan(85) then
				self.ValianceInsideCatapult = true;
				break;
			end
		end
	end
	local state = self.MovementState;
	if self.ValianceInsideCatapult and self.Status == Actor.STABLE and (state == Actor.STAND or state == Actor.WALK or state == Actor.RUN) and not self:GetController():IsState(Controller.BODY_WALKCROUCH)
	and not self:NumberValueExists("Valiance_RidingHorse") then
		local missing = STANDING_HEIGHT - SceneMan:FindAltitude(self.Pos, 40, 1);
		if missing > 0 and self.Vel.Y > -2 then
			self.Vel = Vector(self.Vel.X, math.min(self.Vel.Y, -math.min(missing * 0.3, 1.5) - 0.3));
		end
	end
end

function Crew.Update(self)
	local input = self.ValianceCrewInput;
	self.ValianceCrewInput = false;
	if self.ValianceCrewing then
		updateCrewing(self, input);
		return;
	end
	holdUp(self);
	
	local player = self:IsPlayerControlled();
	if not Shared.CanStart(self) or not player and self.AIMode ~= Actor.AIMODE_SENTRY then
		self.ValianceCrewInReach = false;
		return;
	end
	if input then
		local catapult, role = findCatapult(self);
		if catapult then
			getOn(self, catapult, role);
			self.ValianceCrewInReach = false;
		end
		return;
	end
	if self.ValianceCrewSearchTimer:IsPastSimMS(self.ValianceCrewSearchDelay) then
		self.ValianceCrewSearchTimer:Reset();
		local catapult, role = findCatapult(self);
		self.ValianceCrewInReach = catapult ~= nil and role or false;
		-- Computers that stand guard next to one use it when there's somebody to shoot at, and climb in only when they're told to
		if not player and role == "Gunner" and getClosestEnemyDistance(self, self.Pos) > DANGER * 1.5 and findShot(self, catapult) then
			getOn(self, catapult, role);
			return;
		end
	end
	if player and self.ValianceCrewInReach and not self.ItemInReach then
		drawText(self, 0, self.ValianceCrewInReach == "Gunner" and "Pick Up: use the catapult" or "Pick Up: climb into the spoon");
	end
end

return Crew;
