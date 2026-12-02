local fs = zune.fs
local process = zune.process

local runtime = {
	keyword = "local",
	args = table.move(process.args, 2, #process.args, 1, {}),
	env = process.env,
	read = fs.readFile,
	write = fs.writeFile,
	exit = process.exit,
}

function runtime.status(text: string)
	zune.io.stderr:write(text)
end

function runtime.exists(path: string)
	return fs.stat(path).kind ~= "none"
end

function runtime.makeDir(path: string)
	fs.makeDir(path, true)
end

function runtime.request(url: string, headers: { [string]: string }, body: string?)
	local response = zune.net.http.request(url, {
		method = if body then "POST" else "GET",
		headers = headers,
		body = body,
	})
	return response.ok, response.status_code, response.body
end

function runtime.run(path: string, args: { string })
	local result = process.run("zune", { "run", path, table.unpack(args) }, {
		stdin = "inherit",
		stdout = "inherit",
		stderr = "inherit",
	})
	return result.ok
end

return runtime
