local fileManager = {}

function fileManager:Initialize(saveLoadHandler)
	self.saveLoadHandler = saveLoadHandler;
end

function fileManager:ReadOrWriteTable(path, tab)
	if not LuaMan:FileExists(path) then
		self:WriteTableToFile("Mods/" .. path, tab);
		return tab;
	end

	ExtensionMan.print_notice("[FILEMANAGER] Reading", "File: " .. path:match("[^/]+$"));
	tab = self:ReadFileAsTable("Mods/" .. path);
	return tab;
end

function fileManager:ReadFile(path)
	if not LuaMan:FileExists(path) then
		ExtensionMan.print_notice("[FILEMANAGER] '", path .. "' File doesn't exist.");
		return;
	end
	local fileID = LuaMan:FileOpen(path, "r");
	local strTab = {};
	local i = 1;
	while not LuaMan:FileEOF(fileID) do
		strTab[i] = LuaMan:FileReadLine(fileID);
		i = i + 1;
	end
	LuaMan:FileClose(fileID);
	return table.concat(strTab);
end

function fileManager:WriteToFile(path, str)
	ExtensionMan.print_notice("[FILEMANAGER] Writing", "File: " .. path);
	local fileID = LuaMan:FileOpen(path, "w");
	LuaMan:FileWriteLine(fileID, str);
	LuaMan:FileClose(fileID);
end

function fileManager:ReadFileAsTable(file)
	local fileStr = self:ReadFile(file);
	if fileStr == "" then
		fileStr = "{}";
	end

	return self.saveLoadHandler:DeserializeTable(fileStr);
end

function fileManager:WriteTableToFile(path, tab)
	local tabStr = self.saveLoadHandler:SerializeTable(tab);
	self:WriteToFile(path, tabStr);
end

return fileManager;