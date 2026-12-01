Output assets/example.gif

Require go
Require embr

Set Shell "bash"
Set FontSize 20
Set Width 1200
Set Height 800

Hide
Type "go build -o /tmp/create-aoc-demo/bin/create-aoc . && export PATH=/tmp/create-aoc-demo/bin:$PATH && rm -rf /tmp/create-aoc-demo/work && mkdir /tmp/create-aoc-demo/work && cd /tmp/create-aoc-demo/work && clear"
Enter
Sleep 3s
Show

Sleep 500ms
Type "create-aoc"
Sleep 500ms
Enter

Wait+Screen /Runtime/
Sleep 1s
Enter

Wait+Screen /Year/
Sleep 1s
Enter

Wait+Screen /Project name/
Sleep 1s
Enter

Wait+Screen /Session cookie/
Sleep 1s
Enter

Wait+Screen /VS Code/
Sleep 1s
Down
Sleep 500ms
Type "x"
Sleep 1s
Enter

Sleep 1s Enter
Sleep 1s Enter
Sleep 1s Enter

Wait+Screen /Created/
Sleep 1500ms

Type "cd 2026 && clear && embr run create 1"
Sleep 500ms
Enter
Wait+Screen /Done/
Sleep 1s

Type "cat day-01/main.luau"
Sleep 500ms
Enter
Sleep 4s

Hide
Type "cd ~ && rm -rf /tmp/create-aoc-demo"
Enter
