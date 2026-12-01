package main

import (
	"bytes"
	"embed"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"text/template"
	"time"

	"github.com/charmbracelet/huh"
)

//go:embed all:template
var templateFiles embed.FS

type Options struct {
	Runtime string
	Name    string
	Year    int
	Session string
	Editors []string
	Selene  bool
	Minimal bool
	Git     bool
	Hidden  []string
}

func main() {
	currentYear := time.Now().Year()
	options := Options{
		Runtime: "zune",
		Editors: []string{"zed", "editorconfig"},
		Selene:  true,
		Minimal: true,
		Git:     true,
	}
	year := strconv.Itoa(currentYear)

	dir := ""
	if len(os.Args) > 1 {
		dir = os.Args[1]
	}

	nameGroup := huh.NewGroup(
		huh.NewInput().
			Title("Project name").
			PlaceholderFunc(func() string {
				return strings.TrimSpace(year)
			}, &year).
			Value(&dir).
			Validate(checkTarget),
	).WithHideFunc(func() bool {
		return len(os.Args) > 1
	})

	form := huh.NewForm(
		huh.NewGroup(
			huh.NewSelect[string]().
				Title("Runtime").
				Options(
					huh.NewOption("Zune", "zune"),
					huh.NewOption("Seal", "seal"),
				).
				Value(&options.Runtime),
			huh.NewInput().
				Title("Year").
				Value(&year).
				Validate(func(value string) error {
					parsed, err := strconv.Atoi(strings.TrimSpace(value))
					if err != nil || parsed < 2015 || parsed > currentYear {
						return fmt.Errorf("pick a year from 2015 to %d", currentYear)
					}
					return nil
				}),
		),
		nameGroup,
		huh.NewGroup(
			huh.NewInput().
				Title("Session cookie").
				Description("The session cookie from adventofcode.com, saved to .env. Leave it empty to add it later").
				EchoMode(huh.EchoModePassword).
				Value(&options.Session),
		),
		huh.NewGroup(
			huh.NewMultiSelect[string]().
				Title("Editor configuration").
				Description("Space or x to toggle, enter to continue").
				Options(
					huh.NewOption("Zed (.zed)", "zed"),
					huh.NewOption("VS Code (.vscode)", "vscode"),
					huh.NewOption("EditorConfig (.editorconfig)", "editorconfig"),
				).
				Value(&options.Editors),
			huh.NewConfirm().
				Title("Set up Selene?").
				Description("Adds selene.toml, a std for the runtime, and Selene to rokit.toml").
				Value(&options.Selene),
			huh.NewConfirm().
				Title("Hide config files?").
				Description("Hides .env, aoc, rokit.toml, editor folders and other config in Zed and VS Code").
				Value(&options.Minimal),
			huh.NewConfirm().
				Title("Initialize a git repository?").
				Value(&options.Git),
		),
	)

	if err := form.Run(); err != nil {
		if errors.Is(err, huh.ErrUserAborted) {
			os.Exit(130)
		}
		fail(err)
	}

	options.Year, _ = strconv.Atoi(strings.TrimSpace(year))
	options.Session = strings.TrimSpace(options.Session)
	if dir == "" {
		dir = strconv.Itoa(options.Year)
	}
	if err := checkTarget(dir); err != nil {
		fail(err)
	}
	options.Name = filepath.Base(dir)

	if options.Selene {
		options.Hidden = append(options.Hidden, "selene.toml", options.Runtime+".yml")
	}
	if options.Minimal {
		options.Hidden = append(options.Hidden, ".env", ".gitignore", ".luaurc", "aoc", "ember.toml", "ember.lock", "rokit.toml", "README.md")
		if options.Runtime == "seal" {
			options.Hidden = append(options.Hidden, ".seal")
		}
		for _, editor := range options.Editors {
			options.Hidden = append(options.Hidden, "."+editor)
		}
	}

	layers := []string{"base", "aoc", options.Runtime, "ember"}
	layers = append(layers, options.Editors...)
	if options.Selene {
		layers = append(layers, "selene", "selene-"+options.Runtime)
	}

	for _, layer := range layers {
		if err := copyLayer(layer, dir, options); err != nil {
			fail(err)
		}
	}

	installed := false
	if options.Runtime == "seal" {
		if err := setupSeal(dir); err != nil {
			fmt.Fprintln(os.Stderr, "\nCouldn't generate Seal's typedefs:", err)
			fmt.Fprintln(os.Stderr, "Run `rokit install`, then `seal setup project` in the project to add them.")
		} else {
			installed = true
		}
	}

	if options.Git {
		git := exec.Command("git", "init", "--quiet")
		git.Dir = dir
		if err := git.Run(); err != nil {
			fmt.Fprintln(os.Stderr, "Couldn't run git init:", err)
		}
	}

	fmt.Printf("\nCreated %s. Next:\n  cd %s\n", options.Name, dir)
	if !installed {
		fmt.Println("  rokit install")
	}
	if options.Session == "" {
		fmt.Println("  put your session cookie in .env")
	}
	if options.Year == currentYear {
		fmt.Println("  embr run today")
	} else {
		fmt.Println("  embr run create 1")
	}
}

func checkTarget(dir string) error {
	if strings.TrimSpace(dir) == "" {
		return nil
	}
	entries, err := os.ReadDir(dir)
	if err == nil && len(entries) > 0 {
		return fmt.Errorf("%s already exists and isn't empty", dir)
	}
	return nil
}

func copyLayer(layer string, dir string, options Options) error {
	files, err := fs.Sub(templateFiles, "template/"+layer)
	if err != nil {
		return err
	}

	return fs.WalkDir(files, ".", func(path string, entry fs.DirEntry, err error) error {
		if err != nil {
			return err
		}

		target := filepath.Join(dir, filepath.FromSlash(path))
		if entry.IsDir() {
			return os.MkdirAll(target, 0o755)
		}

		data, err := fs.ReadFile(files, path)
		if err != nil {
			return err
		}

		parsed, err := template.New(path).Parse(string(data))
		if err != nil {
			return fmt.Errorf("%s/%s: %w", layer, path, err)
		}

		var output bytes.Buffer
		if err := parsed.Execute(&output, options); err != nil {
			return fmt.Errorf("%s/%s: %w", layer, path, err)
		}

		mode := os.FileMode(0o644)
		if entry.Name() == ".env" {
			mode = 0o600
		}
		return os.WriteFile(target, output.Bytes(), mode)
	})
}

func setupSeal(dir string) error {
	install := exec.Command("rokit", "install")
	install.Dir = dir
	install.Stdin = os.Stdin
	install.Stdout = os.Stdout
	install.Stderr = os.Stderr
	if err := install.Run(); err != nil {
		return err
	}

	scratch := filepath.Join(dir, ".seal-setup")
	if err := os.Mkdir(scratch, 0o755); err != nil {
		return err
	}
	defer os.RemoveAll(scratch)

	setup := exec.Command("seal", "setup", "custom", "--codebase", "project", "--editor", "zed", "--typedefs", "gen", "--git", "false")
	setup.Dir = scratch
	if output, err := setup.CombinedOutput(); err != nil {
		return fmt.Errorf("%w\n%s", err, output)
	}

	return os.Rename(filepath.Join(scratch, ".seal"), filepath.Join(dir, ".seal"))
}

func fail(err error) {
	fmt.Fprintln(os.Stderr, "error:", err)
	os.Exit(1)
}
