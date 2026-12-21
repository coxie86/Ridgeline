package main

import (
	"archive/zip"
	"os"
	"path/filepath"
	"testing"
)

func TestVersions(t *testing.T) {
	if !newer("v0.100.0", "v0.99.0") || newer("v1.0.0", "v1.0.0") || newer("v0.3.0", "v0.38.0") || newer("../../bad", "") {
		t.Fatal("version comparison")
	}
}
func TestUnsafe(t *testing.T) {
	dir := t.TempDir()
	file := filepath.Join(dir, "bad.zip")
	f, _ := os.Create(file)
	z := zip.NewWriter(f)
	z.Create("../escape")
	z.Close()
	f.Close()
	if extract(file, dir) == nil {
		t.Fatal("accepted unsafe path")
	}
}
func TestPackages(t *testing.T) {
	if os.Getenv("LIVE_TEST") == "" {
		t.Skip("requires private release access")
	}
	for _, p := range []string{"Windows", "Linux"} {
		dir := t.TempDir()
		if e := install(dir, "v0.38.0", p); e != nil {
			t.Fatal(e)
		}
		if !ready(filepath.Join(dir, "v0.38.0"), p) {
			t.Fatal(p)
		}
	}
}
