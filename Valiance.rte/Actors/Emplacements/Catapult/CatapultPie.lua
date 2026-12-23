-- Pie menu of whoever is working a catapult. The catapult looks at this on its next update.
function CatapultLoad(pieMenuOwner, pieMenu, pieSlice)
	pieMenuOwner:SetStringValue("Valiance_EngineLoad", string.match(pieSlice.PresetName, "^Load (.+) Valiance Catapult$"));
end
