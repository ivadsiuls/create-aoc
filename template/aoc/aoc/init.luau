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

local GRAPH_WIDTH = 40
local GRAPH_HEIGHT = 4
local BLOCKS = { "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█" }
local PARTIALS = { "▏", "▎", "▍", "▌", "▋", "▊", "▉", "█" }
local COLORS = { "\27[36m", "\27[35m" }
local DIM = "\27[2m"
local RESET = "\27[0m"

local function duration(seconds: number)
	if seconds < 0.000_001 then
		return string.format("%.0f ns", seconds * 1_000_000_000)
	elseif seconds < 0.001 then
		return string.format("%.2f μs", seconds * 1_000_000)
	elseif seconds < 1 then
		return string.format("%.2f ms", seconds * 1_000)
	end
	return string.format("%.2f s", seconds)
end

local function commas(value: number)
	local text = tostring(math.floor(value))
	local replaced
	repeat
		text, replaced = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	until replaced == 0
	return text
end

local function pad(text: string, width: number)
	return text .. string.rep(" ", width - (utf8.len(text) or #text))
end

local function row(label: string, value: string, seconds: number)
	print(string.format("  %-8s%-24s%s%s%s", label, value, DIM, duration(seconds), RESET))
end

type Run = {
	part: number,
	times: { number },
	mean: number,
	unstable: boolean,
}

local function report(run: Run)
	local color = COLORS[run.part]
	local sorted = table.clone(run.times)
	table.sort(sorted)

	local count = #sorted
	local variance = 0
	for _, time in sorted do
		variance += (time - run.mean) ^ 2
	end
	local function at(fraction: number)
		return sorted[math.max(1, math.ceil(count * fraction))]
	end

	local low = sorted[1]
	local high = at(0.99)
	local perSecond = if run.mean > 0 then `{commas(1 / run.mean)} runs/s` else "too fast to time"

	print(
		`  {color}Part {run.part}{RESET}  \27[1m{duration(run.mean)}{RESET} ± {duration(math.sqrt(variance / count))}`
			.. `  {DIM}·  {perSecond}  ·  {duration(run.mean * count)} in all{RESET}`
	)
	print(`          {pad("min", 8)}{pad(duration(low), 14)}{pad("p95", 6)}{duration(at(0.95))}`)
	print(`          {pad("median", 8)}{pad(duration(at(0.5)), 14)}{pad("p99", 6)}{duration(high)}`)
	print(`          {pad("first", 8)}{pad(duration(run.times[1]), 14)}{pad("max", 6)}{duration(sorted[count])}`)
	if run.unstable then
		print(`          \27[33mReturned different answers across runs. Does it change state outside itself?{RESET}`)
	end
	print()

	-- How the run times are spread out, from the fastest run to the 99th percentile.
	-- A clock only ticks so finely, so there are never more bins than ticks between the two,
	-- and each bin is stretched over the columns it covers
	local span = high - low
	local tick = math.huge
	for index = 2, count do
		local step = sorted[index] - sorted[index - 1]
		if step > 1e-10 and step < tick then
			tick = step
		end
	end
	local binCount = if span > 0 then math.min(GRAPH_WIDTH, math.floor(span / tick + 0.5) + 1) else 1
	local counts = table.create(binCount, 0)
	local hidden = 0
	for _, time in sorted do
		if time > high then
			hidden += 1
		else
			local bin = if span > 0 then math.min(binCount, math.floor((time - low) / span * binCount) + 1) else 1
			counts[bin] += 1
		end
	end
	local bins = table.create(GRAPH_WIDTH, 0)
	for column = 1, GRAPH_WIDTH do
		bins[column] = counts[math.floor((column - 1) * binCount / GRAPH_WIDTH) + 1]
	end
	local tallest = math.max(table.unpack(bins))
	for level = GRAPH_HEIGHT - 1, 0, -1 do
		local line = table.create(GRAPH_WIDTH, " ")
		for column, amount in bins do
			local eighths = math.clamp(math.ceil(amount / tallest * GRAPH_HEIGHT * 8) - level * 8, 0, 8)
			if eighths > 0 then
				line[column] = BLOCKS[eighths]
			end
		end
		print(`          {color}{table.concat(line)}{RESET}`)
	end
	local highLabel = duration(high)
	local note = if hidden > 0 then `  {commas(hidden)} slower runs not shown` else ""
	print(`          {DIM}{pad(duration(low), GRAPH_WIDTH - utf8.len(highLabel) :: number)}{highLabel}{note}{RESET}`)
	print()

	-- The average time of each stretch of runs, in order, to show warmup and drift
	if count >= 2 then
		local columns = math.min(GRAPH_WIDTH, count)
		local averages = table.create(columns, 0)
		for column = 1, columns do
			local first = math.floor((column - 1) * count / columns) + 1
			local last = math.floor(column * count / columns)
			local sum = 0
			for index = first, last do
				sum += run.times[index]
			end
			averages[column] = sum / (last - first + 1)
		end
		local slowest = math.max(table.unpack(averages))
		local line = table.create(columns, "")
		for column, average in averages do
			line[column] = BLOCKS[math.clamp(math.ceil(average / slowest * 8), 1, 8)]
		end
		print(`          {color}{table.concat(line)}{RESET}  {DIM}run 1 → {commas(count)}{RESET}`)
		print()
	end
end

local function compare(runs: { Run })
	local total = 0
	for _, run in runs do
		total += run.mean
	end
	if total <= 0 then
		return
	end

	for _, run in runs do
		local share = run.mean / total
		local cells = share * 30
		local bar = string.rep("█", math.floor(cells))
		local eighths = math.floor((cells % 1) * 8)
		if eighths > 0 then
			bar ..= PARTIALS[eighths]
		end
		if bar == "" then
			bar = PARTIALS[1]
		end
		print(`  {pad(`Part {run.part}`, 8)}{COLORS[run.part]}{pad(bar, 31)}{RESET}{string.format("%5.1f%%", share * 100)}`)
	end

	local first, second = runs[1], runs[2]
	if first and second and first.mean > 0 and second.mean > 0 then
		local faster, slower = first, second
		if second.mean < first.mean then
			faster, slower = second, first
		end
		print(`  {DIM}Part {faster.part} is {string.format("%.1f", slower.mean / faster.mean)}× faster than part {slower.part}{RESET}`)
	end
end

function aoc.day(day: number)
	local args = runtime.args
	local submitting = table.find(args, "--submit") ~= nil
	local average = table.find(args, "--average") ~= nil
	local countAt = table.find(args, "--count")
	local count = if countAt then tonumber(args[countAt + 1]) :: number elseif average then 10_000 else 1
	local input = aoc.input(day)
	local total = 0
	local runs: { Run } = {}

	if count > 1 then
		print(`\27[1mDay {day}{RESET}  {DIM}{commas(count)} runs, average per run{RESET}`)
	else
		print(`\27[1mDay {day}{RESET}`)
	end

	-- What timing costs by itself: two clock reads around a call that does nothing.
	-- Every run below has this taken off, so only the part function's own code is timed
	local function nothing() end
	local samples = table.create(1_000, 0)
	for index = 1, 1_000 do
		local before = os.clock()
		nothing()
		samples[index] = os.clock() - before
	end
	table.sort(samples)
	local overhead = samples[500]

	return {
		input = input,
		answer = function(part: number, solve: () -> any)
			local value = nil
			local times = table.create(count, 0)
			local unstable = false
			local loopStarted = os.clock()
			local nextDraw = loopStarted + 0.25
			local drawn = false
			for index = 1, count do
				local before = os.clock()
				local result = solve()
				local after = os.clock()
				times[index] = math.max(0, after - before - overhead)

				if index == 1 then
					value = result
				elseif result ~= value then
					unstable = true
				end

				if after > nextDraw then
					local left = (after - loopStarted) / index * (count - index)
					runtime.status(
						`\r\27[2K  Part {part}  {DIM}run {commas(index)} of {commas(count)}, about {duration(left)} left{RESET}`
					)
					nextDraw = after + 0.1
					drawn = true
				end
			end
			if drawn then
				runtime.status("\r\27[2K")
			end

			local sum = 0
			for _, time in times do
				sum += time
			end
			local mean = sum / count
			total += mean

			row(`Part {part}`, if value == nil then "no answer yet" else tostring(value), mean)
			if submitting and value ~= nil then
				print(`          {send(day, part, value)}`)
			end
			if value ~= nil then
				table.insert(runs, {
					part = part,
					times = times,
					mean = mean,
					unstable = unstable,
				})
			end

			if part == 2 then
				row("Total", "", total)

				if average and #runs > 0 then
					print()
					for _, run in runs do
						report(run)
					end
					compare(runs)
				end
			end
		end,
	}
end

return aoc
