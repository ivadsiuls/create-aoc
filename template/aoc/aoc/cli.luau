local aoc = require("@aoc")
local runtime = require("./runtime")

local function fail(message: string): never
	print(message)
	return runtime.exit(1)
end

local command = runtime.args[1]
local day: number? = nil
local count: number? = nil
local average = false

local index = 2
while index <= #runtime.args do
	local argument = runtime.args[index]
	if argument == "--average" then
		average = true
	elseif argument == "--count" then
		index += 1
		count = tonumber(runtime.args[index])
		if not count or count < 1 or count % 1 ~= 0 then
			fail("--count needs a whole number above 0, like `--count 100`")
		end
	elseif not day and tonumber(argument) then
		day = tonumber(argument)
	else
		fail(`{argument} isn't a day or an option. Try \`embr run {command} 3 --count 100 --average\``)
	end
	index += 1
end

if average and count == 1 then
	fail("--average needs more than one run. Leave out --count to do 10,000")
end

if not day then
	local now = os.date("!*t", os.time() - 5 * 60 * 60)
	if now.year ~= aoc.year or now.month ~= 12 or now.day > 25 then
		fail(`It isn't December {aoc.year}, so there's no puzzle today. Pass a day, like \`embr run {command} 1\``)
	end
	day = now.day
end

if day < 1 or day > 25 or day % 1 ~= 0 then
	fail(`{day} isn't a day between 1 and 25`)
end

local folder = aoc.folder(day)
local main = `{folder}/main.luau`

if command == "create" or (command == "today" and not runtime.exists(main)) then
	if runtime.exists(main) then
		fail(`{main} already exists`)
	end

	runtime.makeDir(folder)
	runtime.write(main, string.gsub([[
KEYWORD aoc = require("@aoc")

KEYWORD day = aoc.day(DAY)

KEYWORD function part1()
	return nil
end

KEYWORD function part2()
	return nil
end

day.answer(1, part1)
day.answer(2, part2)
]], "%u+", { KEYWORD = runtime.keyword, DAY = tostring(day) }))
	print(`Created {main}`)

	if aoc.session() then
		aoc.input(day)
	else
		print("Put your session cookie in .env to download the input")
	end

	if command == "create" then
		return
	end
end

if not runtime.exists(main) then
	fail(`{main} doesn't exist. Run \`embr run create {day}\` first`)
end

local options = {}
if command == "submit" then
	table.insert(options, "--submit")
end
if count then
	table.insert(options, "--count")
	table.insert(options, tostring(count))
end
if average then
	table.insert(options, "--average")
end

if not runtime.run(main, options) then
	runtime.exit(1)
end
