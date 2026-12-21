package main

import (
	"archive/zip"
	"bufio"
	"crypto/sha1"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"strconv"
	"strings"
	"time"
)

const repo = "https://api.github.com/repos/coxie86/Ridgeline/"

var version = regexp.MustCompile(`^v[0-9]{1,8}\.[0-9]{1,8}\.[0-9]{1,8}$`)

func newer(a, b string) bool {
	if !version.MatchString(a) {
		return false
	}
	if b == "" {
		return true
	}
	parts := strings.Split(b[1:], ".")
	for i, n := range strings.Split(a[1:], ".") {
		x, _ := strconv.Atoi(n)
		y, _ := strconv.Atoi(parts[i])
		if x != y {
			return x > y
		}
	}
	return false
}

func ready(dir, platform string) bool {
	files := []string{"Ridgeline.exe", "Ridgeline.pck"}
	if platform == "Linux" {
		files = []string{"Ridgeline/play.sh", "Ridgeline/project.godot", "Ridgeline/runtime/Godot"}
	}
	for _, name := range files {
		info, e := os.Stat(filepath.Join(dir, name))
		if e != nil || !info.Mode().IsRegular() || info.Size() == 0 {
			return false
		}
	}
	return true
}

func extract(file, dir string) error {
	z, e := zip.OpenReader(file)
	if e != nil {
		return e
	}
	defer z.Close()
	root, e := os.OpenRoot(dir)
	if e != nil {
		return e
	}
	defer root.Close()
	remaining := int64(1024 << 20)
	for _, f := range z.File {
		if f.FileInfo().IsDir() {
			continue
		}
		name, e := filepath.Localize(f.Name)
		if e != nil || !f.Mode().IsRegular() || f.UncompressedSize64 > uint64(remaining) {
			return fmt.Errorf("invalid archive entry %q", f.Name)
		}
		remaining -= int64(f.UncompressedSize64)
		if e = root.MkdirAll(filepath.Dir(name), 0755); e != nil {
			return e
		}
		src, e := f.Open()
		if e != nil {
			return e
		}
		mode := os.FileMode(0644)
		if f.Name == "Ridgeline/play.sh" || f.Name == "Ridgeline/runtime/Godot" {
			mode = 0755
		}
		dst, e := root.OpenFile(name, os.O_CREATE|os.O_EXCL|os.O_WRONLY, mode)
		if e != nil {
			src.Close()
			return e
		}
		_, e = io.Copy(dst, src)
		src.Close()
		closed := dst.Close()
		if e != nil {
			return e
		}
		if closed != nil {
			return closed
		}
	}
	return nil
}

func get(url string, timeout time.Duration) (io.ReadCloser, error) {
	client := http.Client{Timeout: timeout}
	response, e := client.Get(url)
	if e != nil {
		return nil, e
	}
	if response.StatusCode != http.StatusOK {
		response.Body.Close()
		return nil, fmt.Errorf("GitHub returned %s", response.Status)
	}
	return response.Body, nil
}

func api(path, key string) (string, error) {
	body, e := get(repo+path, 15*time.Second)
	if e != nil {
		return "", e
	}
	defer body.Close()
	var fields map[string]json.RawMessage
	if e = json.NewDecoder(io.LimitReader(body, 2<<20)).Decode(&fields); e != nil {
		return "", e
	}
	var value string
	e = json.Unmarshal(fields[key], &value)
	return value, e
}

func install(base, tag, platform string) error {
	asset := "contents/" + tag + "/Ridgeline-3D-" + tag[1:] + "-" + platform + ".zip?ref=downloads"
	sha, e := api(asset, "sha")
	if e != nil {
		return e
	}
	tmp, e := os.MkdirTemp(base, ".update-")
	if e != nil {
		return e
	}
	defer os.RemoveAll(tmp)
	file := filepath.Join(tmp, "download.zip")
	f, e := os.Create(file)
	if e != nil {
		return e
	}
	defer f.Close()
	fmt.Println("Downloading", tag, "for", platform, "...")
	url := "https://raw.githubusercontent.com/coxie86/Ridgeline/downloads/" + strings.TrimSuffix(strings.TrimPrefix(asset, "contents/"), "?ref=downloads")
	body, e := get(url, 15*time.Minute)
	if e != nil {
		return e
	}
	defer body.Close()
	if _, e = io.Copy(f, io.LimitReader(body, 101<<20)); e != nil {
		return e
	}
	size, e := f.Seek(0, io.SeekCurrent)
	if e != nil {
		return e
	}
	if _, e = f.Seek(0, 0); e != nil {
		return e
	}
	// GitHub contents API identifies a file by its Git blob ID.
	h := sha1.New()
	fmt.Fprintf(h, "blob %d\x00", size)
	if _, e = io.Copy(h, f); e != nil {
		return e
	}
	if fmt.Sprintf("%x", h.Sum(nil)) != sha {
		return fmt.Errorf("download failed verification")
	}
	f.Close()
	stage := filepath.Join(tmp, "game")
	if e = os.Mkdir(stage, 0700); e != nil {
		return e
	}
	if e = extract(file, stage); e != nil {
		return e
	}
	if !ready(stage, platform) {
		return fmt.Errorf("missing game files")
	}
	return os.Rename(stage, filepath.Join(base, tag))
}

func run() error {
	platform := "Linux"
	if runtime.GOOS == "windows" {
		platform = "Windows"
	}
	home, e := os.UserHomeDir()
	if e != nil {
		return e
	}
	data := os.Getenv("XDG_DATA_HOME")
	if platform == "Windows" {
		data = os.Getenv("LOCALAPPDATA")
	} else if !filepath.IsAbs(data) {
		data = filepath.Join(home, ".local", "share")
	}
	if !filepath.IsAbs(data) {
		return fmt.Errorf("missing local data directory")
	}
	base := filepath.Join(data, "Ridgeline", "versions")
	if e = os.MkdirAll(base, 0700); e != nil {
		return e
	}
	entries, e := os.ReadDir(base)
	if e != nil {
		return e
	}
	current := ""
	for _, entry := range entries {
		if entry.IsDir() && newer(entry.Name(), current) && ready(filepath.Join(base, entry.Name()), platform) {
			current = entry.Name()
		}
	}
	fmt.Println("RIDGELINE    /    Checking for updates...")
	tag, e := api("releases/latest", "tag_name")
	if e == nil && !version.MatchString(tag) {
		e = fmt.Errorf("invalid release tag")
	}
	if e == nil && newer(tag, current) {
		e = install(base, tag, platform)
		if e == nil {
			current = tag
		}
	}
	if e != nil {
		fmt.Println("Update unavailable.", e)
		if current == "" {
			return fmt.Errorf("First launch needs internet access. Check your connection and available disk space, then retry.")
		}
		fmt.Println("Using installed copy.")
	}
	fmt.Println("Starting Ridgeline", current)
	dir := filepath.Join(base, current)
	game := exec.Command(filepath.Join(dir, "Ridgeline.exe"), os.Args[1:]...)
	if platform == "Linux" {
		dir = filepath.Join(dir, "Ridgeline")
		game = exec.Command("/bin/sh", append([]string{"play.sh"}, os.Args[1:]...)...)
	}
	game.Dir = dir
	game.Stdout = os.Stdout
	game.Stderr = os.Stderr
	return game.Run()
}

func main() {
	if e := run(); e != nil {
		fmt.Println(e)
		if runtime.GOOS == "windows" {
			fmt.Println("Press Enter to close.")
			bufio.NewReader(os.Stdin).ReadString('\n')
		}
		os.Exit(1)
	}
}
