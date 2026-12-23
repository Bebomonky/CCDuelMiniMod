-- Working a catapult or a ballista: the Pick Up key takes hold of it, or climbs into a catapult's spoon if somebody already has, and lets go again.
-- The machine does everything else, see Actors/Emplacements. This passes on what its crew wants it to do.
local Shared = require("Actors/Shared/Scripts/Moves/Shared");
local Crew = {};

local REACH = 35;
-- How far above the ground the middle of a standing warrior is
local STANDING_HEIGHT = 19;
-- How close enemies can get before the computer would rather fight them
local DANGER = 140;
-- How much further players can look while they aim, in pixels
local LOOK_AHEAD = 240;

-- What's different about each of them: where the gunner stands (GunnerX) and has to be to take hold of it (BackX), whether it has room for a Passenger, whether it Aims,
-- PieSlices for the gunner, UseText and Hints on screen, FindShot and Think for the computer, and where the gunner's hands go (GetGrip)
local kinds = {
	Catapult = require("Actors/Emplacements/Catapult/Crewing"),
	Ballista = require("Actors/Emplacements/Ballista/Crewing")
};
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
	-- What Pick Up would do, as shown on screen, or false
	self.ValianceCrewInReach = false;
	self.ValianceCrewSearchTimer = Timer();
	-- Whether they're standing in the middle of a catapult without using it
	self.ValianceInsideEngine = false;
	self.ValianceInsideEngineTimer = Timer();
	self.ValianceCrewSearchDelay = 250;
	self.ValianceCrewHintTimer = Timer();
	self.ValianceCrewAhead = 0;
	-- For the computer
	self.ValianceCrewThinkTimer = Timer();
	self.ValianceCrewThinkDelay = 500;
end

local function getEngine(self)
	local engine = MovableMan:FindObjectByUniqueID(self:GetNumberValue("Valiance_WorkingEngine"));
	if engine and IsACrab(engine) and MovableMan:ValidMO(engine) then
		return ToACrab(engine);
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

local function getKind(engine)
	return kinds[engine:GetStringValue("Valiance_SiegeEngine")];
end

-- The computer only aims, draws and shoots. It gets on and off in Update
local function think(self, engine)
	if self.ValianceCrewing ~= "Gunner" or self.AIMode ~= Actor.AIMODE_SENTRY or engine:GetStringValue("Valiance_EngineState") ~= "Ready" or engine:NumberValueExists("Valiance_EnginePassenger") then
		self.ValianceCrewShot = nil;
		return false, false;
	end
	if self.ValianceCrewThinkTimer:IsPastSimMS(self.ValianceCrewThinkDelay) then
		self.ValianceCrewThinkTimer:Reset();
		self.ValianceCrewShot = getKind(engine).FindShot(self, engine);
	end
	if not self.ValianceCrewShot then
		return false, false;
	end
	return getKind(engine).Think(engine, self.ValianceCrewShot);
end

-- Also follows the catapult if it gets pushed
local function walkToPlace(self, engine, controller)
	local distance = SceneMan:ShortestDistance(self.Pos, engine.Pos + Vector(getKind(engine).GunnerX * engine.FlipFactor, 0), SceneMan.SceneWrapsX).X;
	if math.abs(distance) > 6 then
		self.ValianceCrewWalking = true;
	elseif math.abs(distance) < 3 then
		self.ValianceCrewWalking = false;
	end
	if self.ValianceCrewWalking then
		-- Whoever doesn't aim anywhere would turn around to walk back
		if controller.AnalogAim:MagnitudeIsLessThan(0.1) then
			controller.AnalogAim = Vector(engine.FlipFactor, 0);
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
	local engine = self.ValianceCrewing and getEngine(self);
	if not engine then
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
		fire, draw = think(self, engine);
	end
	setFlag(self, "Valiance_EngineFire", fire);
	setFlag(self, "Valiance_EngineDraw", draw);
	if getKind(engine).Aims and self.ValianceCrewing == "Gunner" then
		if self:IsPlayerControlled() then
			self:SetNumberValue("Valiance_EngineAim", self:GetAimAngle(false));
		elseif self.ValianceCrewShot then
			controller.AnalogAim = Vector(engine.FlipFactor, 0):RadRotate(self.ValianceCrewShot * engine.FlipFactor);
			self:SetNumberValue("Valiance_EngineAim", self.ValianceCrewShot);
		end
	end
	
	Shared.AimForward(controller, engine.FlipFactor);
	for _, state in ipairs(blockedStates) do
		controller:SetState(state, false);
	end
	if self.ValianceCrewing == "Gunner" then
		walkToPlace(self, engine, controller);
	end
end

local function isUsable(self, engine)
	return engine.Health > 0 and math.abs(engine.RotAngle) < 0.8 and math.abs(engine.AngularVel) < 7;
end

-- Returns the engine and what there is to do on it, or nil
local function findEngine(self)
	for actor in MovableMan.Actors do
		if actor:StringValueExists("Valiance_SiegeEngine") and (actor.Team == self.Team or actor.Team == Activity.NOTEAM) and isUsable(self, actor) then
			local back = actor.Pos + Vector(getKind(actor).BackX * actor.FlipFactor, 0);
			if SceneMan:ShortestDistance(self.Pos, back, SceneMan.SceneWrapsX):MagnitudeIsLessThan(REACH) then
				if not actor:NumberValueExists("Valiance_EngineGunner") then
					return ToACrab(actor), "Gunner";
				elseif getKind(actor).HasPassenger and not actor:NumberValueExists("Valiance_EnginePassenger") then
					local state = actor:GetStringValue("Valiance_EngineState");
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

local function getOn(self, engine, role)
	self.ValianceCrewing = role;
	self.ValianceCrewFireHeld = true;
	self.ValianceCrewShot = nil;
	self.ValianceCrewWalking = false;
	self.ValianceCrewHintTimer:Reset();
	self:SetNumberValue("Valiance_WorkingEngine", engine.UniqueID);
	engine:SetNumberValue("Valiance_Engine" .. role, self.UniqueID);
	freeHands(self);
	-- The catapult is on their team now. Without this their feet would take its beam and wheels for the ground, and they'd sink
	self.ValianceCrewIgnoredTeamHits = self.IgnoresTeamHits;
	self.IgnoresTeamHits = true;
	if role == "Gunner" then
		self.ValianceCrewPieSlices = getKind(engine).PieSlices;
		for _, slice in ipairs(self.ValianceCrewPieSlices) do
			self.PieMenu:AddPieSlice(CreatePieSlice(slice, "Valiance.rte"), self, true);
		end
	else
		self.LimbPushForcesAndCollisionsDisabled = true;
	end
end

local function getOff(self, engine, launched)
	local role = self.ValianceCrewing;
	self.ValianceCrewing = false;
	self.ValianceCrewAhead = 0;
	self.IgnoresTeamHits = self.ValianceCrewIgnoredTeamHits;
	for _, name in ipairs({"Valiance_WorkingEngine", "Valiance_EngineFire", "Valiance_EngineDraw", "Valiance_EngineAim", "Valiance_Launched"}) do
		self:RemoveNumberValue(name);
	end
	self:RemoveStringValue("Valiance_EngineLoad");
	if engine then
		engine:RemoveNumberValue("Valiance_Engine" .. role);
	end
	if role == "Gunner" then
		for _, slice in ipairs(self.ValianceCrewPieSlices) do
			self.PieMenu:RemovePieSlicesByPresetName(slice);
		end
	else
		self.LimbPushForcesAndCollisionsDisabled = false;
	end
	takeItemsBack(self);
	if launched then
		self:SendMessage("Valiance_Warcry");
	end
end

local function poseHands(self, engine)
	for i, arm in ipairs({self.FGArm or false, self.BGArm or false}) do
		if arm then
			local offset = SceneMan:ShortestDistance(arm.JointPos, getKind(engine).GetGrip(self, engine, i), SceneMan.SceneWrapsX);
			offset:CapMagnitude(arm.MaxLength);
			arm.HandPos = arm.JointPos + offset;
			arm.RotAngle = offset.AbsRadAngle + (self.HFlipped and math.pi or 0);
		end
	end
end

local function drawText(self, line, text)
	PrimitiveMan:DrawTextPrimitive(ActivityMan:GetActivity():ScreenOfPlayer(self:GetController().Player), self.AboveHUDPos + Vector(0, -12 - 10 * line), text, true, 1);
end

-- Dots like those of any other weapon. Aiming further looks ahead, too
local function showAim(self, engine)
	local screen = ActivityMan:GetActivity():ScreenOfPlayer(self:GetController().Player);
	local direction = Vector(engine.FlipFactor, 0):RadRotate(engine.RotAngle + engine:GetNumberValue("Valiance_EngineAim") * engine.FlipFactor);
	local from = getKind(engine).GetMuzzle(engine);
	for i = 1, 6 do
		local pos = from + direction * (20 + i * 15);
		PrimitiveMan:DrawBoxFillPrimitive(screen, pos, pos + Vector(1, 1), 122);
	end
	local ahead = self:GetController():IsState(Controller.AIM_SHARP) and LOOK_AHEAD or 0;
	self.ValianceCrewAhead = self.ValianceCrewAhead + (ahead - self.ValianceCrewAhead) * 0.1;
	self.ViewPoint = self.ViewPoint + direction * self.ValianceCrewAhead;
end

local function updateCrewing(self, input)
	local engine = getEngine(self);
	local launched = self:NumberValueExists("Valiance_Launched");
	local leave = input or launched or not engine or not isUsable(self, engine) or self.Health <= 0 or self.Status ~= Actor.STABLE;
	if not leave and not self:IsPlayerControlled() and self.ValianceCrewing == "Gunner" and self.ValianceCrewSearchTimer:IsPastSimMS(self.ValianceCrewSearchDelay) then
		self.ValianceCrewSearchTimer:Reset();
		leave = getClosestEnemyDistance(self, self.Pos) < DANGER;
	end
	if leave then
		getOff(self, engine, launched);
		return;
	end
	poseHands(self, engine);
	if self:IsPlayerControlled() and self.ValianceCrewing == "Gunner" and getKind(engine).Aims then
		showAim(self, engine);
	end
	if self:IsPlayerControlled() and not self.ValianceCrewHintTimer:IsPastSimMS(6000) then
		local hints = getKind(engine).Hints[self.ValianceCrewing];
		drawText(self, 1, hints[1]);
		drawText(self, 0, hints[2]);
	end
end

-- The game takes a catapult's beam and wheels for the ground when it looks for a place to put a foot, so those inside one would sink and get stuck.
-- Whoever works it is on its team, which is enough to prevent that. Everybody else gets held up here.
local function holdUp(self)
	if self.ValianceInsideEngineTimer:IsPastSimMS(250) then
		self.ValianceInsideEngineTimer:Reset();
		self.ValianceInsideEngine = false;
		for actor in MovableMan.Actors do
			if actor:StringValueExists("Valiance_SiegeEngine") and SceneMan:ShortestDistance(self.Pos, actor.Pos, SceneMan.SceneWrapsX):MagnitudeIsLessThan(85) then
				self.ValianceInsideEngine = true;
				break;
			end
		end
	end
	local state = self.MovementState;
	if self.ValianceInsideEngine and self.Status == Actor.STABLE and (state == Actor.STAND or state == Actor.WALK or state == Actor.RUN) and not self:GetController():IsState(Controller.BODY_WALKCROUCH)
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
		local engine, role = findEngine(self);
		if engine then
			getOn(self, engine, role);
			self.ValianceCrewInReach = false;
		end
		return;
	end
	if self.ValianceCrewSearchTimer:IsPastSimMS(self.ValianceCrewSearchDelay) then
		self.ValianceCrewSearchTimer:Reset();
		local engine, role = findEngine(self);
		self.ValianceCrewInReach = engine ~= nil and getKind(engine).UseText[role] or false;
		-- Computers that stand guard next to one use it when there's somebody to shoot at, and climb in only when they're told to
		if not player and role == "Gunner" and getClosestEnemyDistance(self, self.Pos) > DANGER * 1.5 and getKind(engine).FindShot(self, engine) then
			getOn(self, engine, role);
			return;
		end
	end
	if player and self.ValianceCrewInReach and not self.ItemInReach then
		drawText(self, 0, self.ValianceCrewInReach);
	end
end

return Crew;
