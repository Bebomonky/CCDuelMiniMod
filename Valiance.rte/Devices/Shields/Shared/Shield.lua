-- Shared by the shields: whether it's steel or wood, and pieces breaking off.
-- Runs after MordhauShieldSystem.lua, which counts the wounds and breaks the whole shield.
-- Needs self.ShieldName, and optionally self.Parts, from the stats file.

function Create(self)
	if not self:NumberValueExists("Valiance_ShieldWood") then
		self:SetNumberValue("Valiance_ShieldWood", math.random() < 0.5 and 1 or 0);
	end
	self.Wood = self:GetNumberValue("Valiance_ShieldWood") == 1;
	
	-- The steel frames come first, then the same ones in wood
	self.FirstFrame = self.Wood and self.FrameCount / 2 or 0;
	self.Frame = self.FirstFrame;
	
	local name = " Valiance " .. self.ShieldName .. (self.Wood and " Wood" or " Steel");
	self.ParrySound = CreateSoundContainer("Impact" .. name, "Valiance.rte");
	self.GibSound = CreateSoundContainer("Gib" .. name, "Valiance.rte");
	self:SetEntryWound("Wound" .. name, "Valiance.rte");
	self:SetExitWound("Wound" .. name, "Valiance.rte");
	
	if self.SoundPitch then
		self.CompliSoundWeaponDropSound.Pitch = self.SoundPitch;
		self.CompliSoundWeaponSwitchSound.Pitch = self.SoundPitch;
	end
	
	if self.Parts then
		self.PartSound = CreateSoundContainer("Piece" .. name, "Valiance.rte");
		self.PartWoundsSeen = self.WoundCount;
	end
end

function Update(self)
	if not self.Parts or self.WoundCount <= self.PartWoundsSeen then
		return;
	end
	
	local worth = self.Blocking and self.BlockingDamageMultiplier or 1;
	local i = 0;
	for wound in self.Wounds do
		i = i + 1;
		if i > self.PartWoundsSeen then
			for _, part in ipairs(self.Parts) do
				local y = wound.ParentOffset.Y;
				if y >= part.Top and y <= part.Bottom then
					part.Wounds = (part.Wounds or 0) + worth;
				end
			end
		end
	end
	self.PartWoundsSeen = self.WoundCount;
	
	for _, part in ipairs(self.Parts) do
		if not part.Broken and (part.Wounds or 0) >= part.WoundLimit then
			part.Broken = true;
			self.PartSound:Play(self.Pos);
			
			local debris = CreateMOSRotating("Shield Piece Debris Valiance", "Valiance.rte");
			debris.Pos = self.Pos + Vector(0, (part.Top + part.Bottom) / 2):RadRotate(self.RotAngle);
			MovableMan:AddParticle(debris);
			debris:GibThis();
			
			if part.FrameAdd then
				self.Frame = self.Frame + part.FrameAdd;
				-- Dents in the missing piece go with it
				for wound in self.Wounds do
					local y = wound.ParentOffset.Y;
					if y >= part.Top and y <= part.Bottom then
						wound.Scale = 0;
					end
				end
				-- Tells arrows and thrown weapons what's still covered
				if part.Top < 0 then
					self:SetNumberValue("Valiance_ShieldCoverTop", part.Bottom);
				else
					self:SetNumberValue("Valiance_ShieldCoverBottom", part.Top);
				end
			end
		end
	end
end
