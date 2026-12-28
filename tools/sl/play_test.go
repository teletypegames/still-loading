package main

import (
	"bytes"
	"strings"
	"testing"
)

// A scripted player that answers everything with a few fixed words reaches the year's end.
func TestPlayToTheEnd(t *testing.T) {
	words := []string{"shelf", "bb", "cal", "bid 0 40", "job 0 0", "n", "a", "h 0 0 70", "buy 1 1", "box", "leave",
		"no", "decline", "y", "0", "1", "c", "accept", "counter"}
	var in strings.Builder
	for i := 0; i < 60000; i++ {
		in.WriteString(words[i%len(words)] + "\n")
	}
	var out bytes.Buffer
	for length := 0; length < 3; length++ {
		out.Reset()
		if err := playIO(1977, length, strings.NewReader(in.String()), &out); err != nil {
			t.Fatal(err)
		}
		if !strings.Contains(out.String(), "score") {
			t.Fatalf("len %d: no year end in the output:\n%s", length, tail(out.String()))
		}
	}
}

func tail(s string) string {
	if len(s) > 2000 {
		return s[len(s)-2000:]
	}
	return s
}
