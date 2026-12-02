const env = require("@std/env")
const fs = require("@std/fs")
const http = require("@std/net/http")
const io = require("@std/io")
const process = require("@std/process")

const runtime = {
	keyword = "const",
	args = env.args,
	env = env.vars.all(),
	read = fs.readfile,
	write = fs.writefile,
	status = io.output.ewrite,
	exit = process.exit,
}

function runtime.exists(path: string)
	return fs.is(path) ~= "NotFound"
end

function runtime.makeDir(path: string)
	fs.makedir(path, { create_missing = true })
end

function runtime.request(url: string, headers: { [string]: string }, body: string?)
	const response = if body
		then http.post({ url = url, headers = headers, body = body })
		else http.get({ url = url, headers = headers })
	return response.ok, response.status.code, response.body
end

function runtime.run(path: string, args: { string })
	const result = process.run({
		program = "seal",
		args = { path, table.unpack(args) },
		stdio = "Inherit",
	})
	return result.ok
end

return runtime
