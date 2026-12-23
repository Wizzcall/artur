--[[
	Contrôle des noms Roblox utilisés dans src/ (sans Studio), avec la base de classes officielle incluse dans Lune :
	  - Instance.new("Classe") et create("Classe", { Propriété = … }) : la classe et ses propriétés existent
	  - variable = Instance.new(...) puis variable.Propriété = … : la propriété existe
	  - Enum.Type.Valeur : la valeur existe
	Lancement : lune run tools/check_api.luau
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local problems, checked = {}, 0
local cache = {}
local function instance(class)
	if cache[class] == nil then
		local ok, made = pcall(roblox.Instance.new, class)
		cache[class] = ok and made or false
	end
	return cache[class]
end
local METHODS = { Parent = true }
local function property(where, class, name)
	checked += 1
	local made = instance(class)
	if not made then
		table.insert(problems, `{where} : classe inconnue {class}`)
	elseif not METHODS[name] then
		local ok, err = pcall(function()
			return made[name]
		end)
		if not ok and string.find(tostring(err), "not a valid member") then
			table.insert(problems, `{where} : {class}.{name} n'existe pas`)
		end
	end
end

local function scan(path)
	for _, entry in fs.readDir(path) do
		local full = path .. "/" .. entry
		if fs.isDir(full) then
			scan(full)
		elseif string.match(entry, "%.luau$") then
			local variables, number = {}, 0
			local source = fs.readFile(full)
			for line in string.gmatch(source, "([^\n]*)\n") do
				number += 1
				local where = `{full}:{number}`
				if string.match(line, "^function") or string.match(line, "^local function") then
					local kept = {} -- les variables d'une fonction ne survivent pas à la suivante
					for name, info in variables do
						kept[name] = info.top and info or nil
					end
					variables = kept
				end
				local indent, name, class = string.match(line, '^(%s*)local ([%w_]+) = Instance%.new%("(%w+)"%)$')
				if name then
					variables[name] = { class = class, top = indent == "" }
					property(where, class, "Name")
				else
					local redefined = string.match(line, "^%s*local ([%w_]+) =")
					if redefined then
						variables[redefined] = nil
					end
				end
				local left = string.match(line, "^%s*([%w_%.,%s]-) = ")
				if left and not string.match(line, "^%s*local ") then
					for variable, field in string.gmatch(left, "([%w_]+)%.([%w_]+)") do
						if variables[variable] then
							property(where, variables[variable].class, field)
						end
					end
				end
				for enum, value in string.gmatch(line, "Enum%.(%w+)%.(%w+)") do
					checked += 1
					if not pcall(function()
						return (roblox.Enum :: any)[enum][value]
					end) then
						table.insert(problems, `{where} : Enum.{enum}.{value} n'existe pas`)
					end
				end
			end
			-- create("Classe", { Propriété = … }) : propriétés du premier niveau de la table
			for class, body in string.gmatch(source, 'create%(%s*"(%w+)",%s*(%b{})') do
				local flatBody = string.gsub(string.sub(body, 2, -2), "%b()", "")
				flatBody = string.gsub(string.gsub(flatBody, "%b{}", ""), "function.-end", "")
				for key in string.gmatch(flatBody, "([%a_][%w_]*) = ") do
					property(full, class, key)
				end
			end
		end
	end
end
scan("src")
for _, problem in problems do
	print("✗ " .. problem)
end
print(`{checked} noms Roblox contrôlés, {#problems} problème(s)`)
process.exit(#problems == 0 and 0 or 1)
