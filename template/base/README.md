# Advent of Code {{.Year}}

Solutions for [Advent of Code {{.Year}}](https://adventofcode.com/{{.Year}}) in {{if eq .Runtime "seal"}}Seal{{else}}Zune{{end}}, made with `create-aoc`.

## Setup

Put your adventofcode.com `session` cookie in `.env`:

```
AOC_SESSION=53616c7465645f5f...
```

Then run `rokit install`.

## Scripts

Leave out the day to use today's puzzle.

- `embr run today` creates today's folder if it's missing, then runs it
- `embr run create [day]` creates `day-NN/main.luau` and downloads the input
- `embr run day [day]` runs `day-NN/main.luau`
- `embr run submit [day]` runs it and submits the answers

`today`, `day` and `submit` take `--count <n>` to run each part `n` times and show the average, and `--average` to add a report with stats and graphs. `--average` without `--count` does 10,000 runs.

```
embr run day 3 --count 500 --average
```

## Solving

```luau
{{if eq .Runtime "seal"}}const{{else}}local{{end}} aoc = require("@aoc")

{{if eq .Runtime "seal"}}const{{else}}local{{end}} day = aoc.day(1)

{{if eq .Runtime "seal"}}const{{else}}local{{end}} function part1()
	return #day.input
end

day.answer(1, part1)
```

`aoc.day(n)` downloads the input to `day-NN/input.txt` once and reads it from disk after that. `day.answer(part, solve)` calls `solve`, then prints the answer and how long the call took. Code outside the part functions, like parsing at the top of the file, is timed as Setup. `day.answer` also takes a plain value, which can't be run more than once. Under `embr run submit` it also sends the answer. Every verdict is saved to `day-NN/answers.txt`, so an answer that was already right or wrong never gets sent twice.
