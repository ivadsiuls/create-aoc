local runtime = require("@self/runtime")

local aoc = {
	year = {{.Year}},
}

local function fail(message: string): never
	print(message)
	return runtime.exit(1)
end

function aoc.folder(day: number)
	return string.format("day-%02d", day)
end

function aoc.session(): string?
	local value = runtime.env.AOC_SESSION
	if not value and runtime.exists(".env") then
		value = string.match(runtime.read(".env"), "AOC_SESSION=([^\r\n]*)")
	end
	value = if value then string.match(value, "^%s*(.-)%s*$") else nil
	if value == "" then
		return nil
	end
	return value
end

local function request(day: number, path: string, body: string?)
	local session = aoc.session()
	if not session then
		fail("AOC_SESSION is empty. Put your adventofcode.com session cookie in .env")
	end

	local ok, status, response = runtime.request(`https://adventofcode.com/{aoc.year}/day/{day}{path}`, {
		["user-agent"] = "github.com/ivadsiuls/create-aoc",
		["content-type"] = "application/x-www-form-urlencoded",
		cookie = `session={session}`,
	}, body)
	if status == 404 then
		fail(`Day {day} of {aoc.year} isn't unlocked yet`)
	elseif not ok then
		fail(`adventofcode.com returned {status}. Your AOC_SESSION in .env is probably wrong or expired`)
	end
	return response
end

function aoc.input(day: number)
	local path = `{aoc.folder(day)}/input.txt`
	if not runtime.exists(path) then
		local input = request(day, "/input")
		runtime.makeDir(aoc.folder(day))
		runtime.write(path, input)
	end
	return (string.gsub(runtime.read(path), "\n$", ""))
end

local function send(day: number, part: number, answer: any)
	local value = tostring(answer)
	local path = `{aoc.folder(day)}/answers.txt`
	local history = if runtime.exists(path) then runtime.read(path) else ""

	for previousPart, verdict, previous in string.gmatch(history, "(%d)\t(%a+)\t([^\n]*)") do
		if tonumber(previousPart) ~= part then
			continue
		end
		if verdict == "right" then
			if previous == value then
				return `Already solved with {value}`
			end
			return `Already solved with {previous}, so {value} wasn't sent`
		elseif previous == value then
			local reason = if verdict == "wrong" then "" else ` (too {verdict})`
			return `{value} was already wrong{reason}, so it wasn't sent`
		end
	end

	local encoded = string.gsub(value, "[^%w%-%.]", function(character)
		return string.format("%%%02X", string.byte(character))
	end)
	local page = request(day, "/answer", `level={part}&answer={encoded}`)

	local message = string.match(page, "<article>(.-)</article>") or page
	message = string.gsub(message, "<[^>]+>", "")
	message = string.gsub(message, "%[.-%]", "")
	message = string.gsub(message, " If you're stuck.-%.", "")
	message = string.gsub(message, "%s+", " ")
	message = string.match(message, "^%s*(.-)%s*$")

	local verdict = if string.find(message, "That's the right answer", 1, true)
		then "right"
		elseif string.find(message, "too high", 1, true) then "high"
		elseif string.find(message, "too low", 1, true) then "low"
		elseif string.find(message, "not the right answer", 1, true) then "wrong"
		else nil
	if verdict then
		runtime.makeDir(aoc.folder(day))
		runtime.write(path, `{history}{part}\t{verdict}\t{value}\n`)
	end

	return message
end

function aoc.submit(day: number, part: number, answer: any)
	print(send(day, part, answer))
end

local function duration(seconds: number)
	if seconds < 0.001 then
		return string.format("%.1f μs", seconds * 1_000_000)
	elseif seconds < 1 then
		return string.format("%.2f ms", seconds * 1_000)
	end
	return string.format("%.2f s", seconds)
end

local function row(label: string, value: string, seconds: number)
	print(string.format("  %-8s%-24s\27[2m%s\27[0m", label, value, duration(seconds)))
end

function aoc.day(day: number)
	local submitting = table.find(runtime.args, "--submit") ~= nil
	local input = aoc.input(day)
	local total = 0

	print(`\27[1mDay {day}\27[0m`)
	local started = os.clock()

	return {
		input = input,
		answer = function(part: number, value: any)
			local elapsed = os.clock() - started
			total += elapsed

			row(`Part {part}`, if value == nil then "no answer yet" else tostring(value), elapsed)
			if submitting and value ~= nil then
				print(`          {send(day, part, value)}`)
			end
			if part == 2 then
				row("Total", "", total)
			end

			started = os.clock()
		end,
	}
end

return aoc
