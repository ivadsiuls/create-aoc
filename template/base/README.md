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

## Solving

```luau
{{if eq .Runtime "seal"}}const{{else}}local{{end}} aoc = require("@aoc")

{{if eq .Runtime "seal"}}const{{else}}local{{end}} day = aoc.day(1)

day.answer(1, #day.input)
```

`aoc.day(n)` downloads the input to `day-NN/input.txt` once and reads it from disk after that. `day.answer(part, value)` prints the answer and how long it took. Part 1's time starts after `aoc.day` loads the input, and part 2's starts after part 1's answer, so parsing counts toward part 1. Under `embr run submit` it also sends the answer. Every verdict is saved to `day-NN/answers.txt`, so an answer that was already right or wrong never gets sent twice.
