package main

import (
	"bytes"
	"testing"
)

func TestPackTextsUnpacksToTheSameCodes(t *testing.T) {
	var texts [][]byte
	for _, words := range []string{"the bench", "the shelf", "", "aaaa", "[x] the \"best\"\nof the bench", "the bench: the end", "Árvíztűrő tükörfúrógép", "ŐSZ Úgy"} {
		codes, problem := screenCodes(words)
		if problem != nil {
			t.Fatal(problem)
		}
		texts = append(texts, codes)
	}
	packed, table := packTexts(texts)
	if len(table) == 0 {
		t.Fatal("no pair was packed")
	}
	for index := range texts {
		if got := unpackText(packed[index], table); !bytes.Equal(got, texts[index]) {
			t.Errorf("text %d: got %v, want %v", index, got, texts[index])
		}
	}
}

func TestScreenCodesRefusesWhatTheScreenCannotShow(t *testing.T) {
	for _, words := range []string{"õ", "#€", "a\\b"} {
		if _, problem := screenCodes(words); problem == nil {
			t.Errorf("%q was taken", words)
		}
	}
}
