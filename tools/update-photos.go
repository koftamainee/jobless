// Update the photo manifest for static hosts without directory listings.
package main

import (
	"encoding/json"
	"fmt"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

func updatePhotos() error {
	folder := filepath.Join("public", "media", "pictures")
	entries, err := os.ReadDir(folder)
	if err != nil {
		return err
	}
	photos := make([]string, 0, len(entries))
	for _, entry := range entries {
		name := entry.Name()
		if strings.HasPrefix(name, ".") {
			continue
		}
		switch strings.ToLower(filepath.Ext(name)) {
		case ".avif", ".gif", ".jpeg", ".jpg", ".png", ".webp":
		default:
			continue
		}
		info, err := os.Stat(filepath.Join(folder, name))
		if os.IsNotExist(err) {
			continue
		}
		if err != nil {
			return err
		}
		if info.Mode().IsRegular() {
			photos = append(photos, strings.ReplaceAll(url.QueryEscape(name), "+", "%20"))
		}
	}
	sort.Strings(photos)
	data, err := json.MarshalIndent(photos, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(filepath.Join(folder, "photos.json"), append(data, '\n'), 0o644)
}

func main() {
	if err := updatePhotos(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
