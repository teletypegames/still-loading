package main

import (
	"bytes"
	"strings"
	"testing"

	"stillloading/sl/sim"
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
	for run := 0; run < 3*len(sim.Editions); run++ {
		edition, length := sim.Editions[run/3], run%3
		out.Reset()
		if err := playIO(edition, 1977, length, strings.NewReader(in.String()), &out); err != nil {
			t.Fatal(err)
		}
		if !strings.Contains(out.String(), "score") {
			t.Fatalf("%d, len %d: no year end in the output:\n%s", edition.Year, length, tail(out.String()))
		}
	}
}

func tail(s string) string {
	if len(s) > 2000 {
		return s[len(s)-2000:]
	}
	return s
}
