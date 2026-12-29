package test

import (
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"testing"

	"stillloading/sl/sim"
)

const (
	screenColumns = 40
	windowColumns = 38 // between a window's walls
	menuCursor    = 2  // a menu entry's words start after its cursor
)

var (
	sayCall   = regexp.MustCompile(`^\s*\+say\s+[^,]+,\s*([^,]+),\s*\w+,\s*(\w+)`)
	entryCall = regexp.MustCompile(`^\s*\+opt(?:back)?\s+[^,]+,\s*([^,]+),\s*\w+,\s*(\w+)`)
	cursorAt  = regexp.MustCompile(`^\s*\+at\s+[^,]+,\s*(\S+)`)
	wordsCall = regexp.MustCompile(`^\s*\+(?:prc\s+|sayc\s+\w+,\s*)(\w+)`)
	tableCall = regexp.MustCompile(`^\s*\+prtab\s+(\w+)_lo\b`)
	printing  = regexp.MustCompile(`^\s*(\+pr|\+say|\+opt|jsr\s+(print|num|line|hline|es_|sh_))`)
	opening   = regexp.MustCompile(`^\s*\+(window|screen)\s`)
	leaving   = regexp.MustCompile(`^\s*(jmp|rts)\b`)
)

// placement is a text and the column it is printed from.
type placement struct {
	where, label string
	column       int
	columns      int // of the screen or the window it is in
}

// placements finds the texts printed at a place the source tells: +say, +opt, and the first text after +at,
// on every branch.
func placements(t *testing.T, symbols map[string]uint16) []placement {
	t.Helper()
	column := func(words string) (int, bool) {
		if number, problem := strconv.Atoi(words); problem == nil {
			return number, true
		}
		value, known := symbols[words]
		return int(value), known
	}
	sources, problem := filepath.Glob("../core/*/*.asm")
	if problem != nil {
		t.Fatal(problem)
	}
	var found []placement
	for _, source := range sources {
		content, problem := os.ReadFile(source)
		if problem != nil {
			t.Fatal(problem)
		}
		columns := screenColumns   // a window's until the next full screen
		cursor, placed := 0, false // before the first +at a branch counts from column 0
		for index, line := range strings.Split(string(content), "\n") {
			where := strings.TrimPrefix(source, "../core/") + ":" + strconv.Itoa(index+1)
			add := func(label string, from int) { found = append(found, placement{where, label, from, columns}) }
			if match := opening.FindStringSubmatch(line); match != nil {
				columns = screenColumns
				if match[1] == "window" {
					columns = windowColumns
				}
				continue
			}
			if match := cursorAt.FindStringSubmatch(line); match != nil {
				cursor, placed = column(match[1])
				continue
			}
			if match := sayCall.FindStringSubmatch(line); match != nil {
				if from, known := column(match[1]); known {
					add(match[2], from)
				}
			} else if match := entryCall.FindStringSubmatch(line); match != nil {
				if from, known := column(match[1]); known {
					add(match[2], from+menuCursor)
				}
			} else if match := wordsCall.FindStringSubmatch(line); match != nil && placed {
				add(match[1], cursor)
			} else if match := tableCall.FindStringSubmatch(line); match != nil && placed {
				add(match[1], cursor)
			}
			switch {
			case printing.MatchString(line):
				placed = false
			case leaving.MatchString(line): // what follows is another branch from the same place
				placed = true
			}
		}
	}
	return found
}

// TestTextsFitWhereTheyArePrinted: no row of any language file runs past the screen's last column.
func TestTextsFitWhereTheyArePrinted(t *testing.T) {
	_, symbols := assemble(t)
	places := placements(t, symbols)
	const fewest = 200
	if len(places) < fewest {
		t.Fatalf("only %d texts found in the sources: the patterns do not match them any more", len(places))
	}
	for _, language := range languages(t) {
		words := map[string][]string{}
		for _, group := range language.Groups {
			words[group.Label] = group.Words
		}
		for _, place := range places {
			for _, text := range words[place.label] {
				for _, row := range strings.Split(text, "\n") {
					if place.column+sim.Columns(row) > place.columns {
						t.Errorf("%s: %s %s %q runs past column %d from column %d", language.Name, place.where, place.label, row, place.columns, place.column)
					}
				}
			}
		}
	}
}
