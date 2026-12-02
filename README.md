<h1 align="center">create-aoc</h1>

<p align="center">A small, opinionated CLI for creating Advent of Code workspaces in Zune (and Seal).</p>
<p align="center">
<code>rokit add --global ivadsiuls/create-aoc</code>
</p>
<br />

<p align="center">
	<img src="assets/example.gif">
</p>

<h2>Prerequisites</h2>

- [Rokit](https://github.com/rojo-rbx/rokit)
- [Ember](https://emberpm.dev/docs/installation)
- An [Advent of Code](https://adventofcode.com) account. Log in, open your browser's dev tools, and copy the `session` cookie's value. `create-aoc` asks for it and saves it to `.env`.

<h2>What do you get?</h2>

- [Zune](https://github.com/Scythe-Technology/zune) or [Seal](https://github.com/seal-runtime/seal)
- An `@aoc` module that downloads your input, caches it, and submits answers
- Ember scripts: `today`, `day`, `create` and `submit`
- [Selene](https://github.com/Kampfkarren/selene)
- [Zed](https://zed.dev), [VS Code](https://code.visualstudio.com) and [EditorConfig](https://editorconfig.org) settings
- An option to hide config files in Zed and VS Code, so you only see your days
- A git repository

<h2>Getting started</h2>

```bash
create-aoc 2026
cd 2026
rokit install
embr run today
```

Leave out the day to use today's puzzle:

```bash
embr run create 3
embr run day 3
embr run submit 3
```

`create` writes `day-03/main.luau` and downloads the input:

```luau
local aoc = require("@aoc")

local day = aoc.day(3)

local function part1()
	return #day.input
end

local function part2()
	return nil
end

day.answer(1, part1)
day.answer(2, part2)
```

`embr run day 3` prints each answer with how long it took:

```
Day 3
  Part 1  289762200               831.90 μs
  Part 2  67156852                612 ns
  Total                           832.51 μs
```

`day.answer` takes the part's function, not its result: `day.answer(1, part1)`, not `part1()`. Only the code inside the part functions is timed, minus the cost of reading the clock, so none of the harness is counted. Code outside `part1` and `part2`, like parsing at the top of the file, isn't timed, so put it inside the parts to count it. Under `embr run submit` the answers are also sent. Verdicts are saved to `day-03/answers.txt`, so the same answer is never sent twice.

<h2>Benchmarking</h2>

`today`, `day` and `submit` take two options:

- `--count <n>` runs each part `n` times and shows the average time per run
- `--average` adds a report for each part. Without `--count`, it does 10,000 runs

```bash
embr run today --average
embr run day 3 --count 500 --average
```

The report shows the mean and standard deviation, runs per second, min, median, p95, p99, max and the first run, along with:

- a histogram of run times from the fastest run to p99
- the average time across the runs in order, so warmup and slowdowns stand out
- each part's share of the total, and how many times faster one part is than the other

A progress line with the time left shows while slow parts run. If a part returns different answers across runs, the report says so, since that usually means it changes state outside itself.

<h2>Development</h2>

```bash
go run . 2026
./scripts/build.sh 0.1.0
vhs assets/example.tape
```

Push a `v*` tag to release.

Input fetching is based on [tomfran/advent-of-code-setup](https://github.com/tomfran/advent-of-code-setup).
