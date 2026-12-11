// Create an Org source file for a new blog post.
package main

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"time"
)

var wordSeparator = regexp.MustCompile("[^a-z0-9]+")

func newPost(title string, now time.Time) (string, error) {
	title = strings.TrimSpace(title)
	if strings.ContainsAny(title, "\r\n") {
		return "", fmt.Errorf("the title must fit on one line")
	}
	slug := strings.Trim(wordSeparator.ReplaceAllString(strings.ToLower(title), "-"), "-")
	if slug == "" {
		return "", fmt.Errorf("the title must contain at least one ASCII letter or digit")
	}
	path := filepath.Join("content", "blog", now.Format(time.DateOnly)+"-"+slug+".org")
	file, err := os.OpenFile(path, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o644)
	if err != nil {
		return "", err
	}
	_, writeErr := fmt.Fprintf(file, "#+title: %s\n#+date: %s\n#+description:\n\n",
		title, now.Format("2006-01-02 15:04:05"))
	closeErr := file.Close()
	if writeErr != nil || closeErr != nil {
		if removeErr := os.Remove(path); removeErr != nil {
			return "", fmt.Errorf("write %s: %v; remove incomplete file: %w", path, errors.Join(writeErr, closeErr), removeErr)
		}
		return "", errors.Join(writeErr, closeErr)
	}
	return path, nil
}

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "Usage: go run tools/new-post.go \"Post title\"")
		os.Exit(2)
	}
	path, err := newPost(os.Args[1], time.Now())
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	fmt.Println(path)
}
