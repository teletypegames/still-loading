package main

import (
	"bytes"
	"testing"
)

func TestPackTextsUnpacksToTheSameCodes(t *testing.T) {
	var texts [][]byte
	for _, words := range []string{"the bench", "the shelf", "", "aaaa", "[x] the \"best\"\nof the bench", "the bench: the end"} {
		codes, err := screenCodes(words)
		if err != nil {
			t.Fatal(err)
		}
		texts = append(texts, codes)
	}
	packed, table := packTexts(texts)
	if len(table) == 0 {
		t.Fatal("no pair was packed")
	}
	for i := range texts {
		if got := unpackText(packed[i], table); !bytes.Equal(got, texts[i]) {
			t.Errorf("text %d: got %v, want %v", i, got, texts[i])
		}
	}
}

func TestScreenCodesRefusesWhatTheScreenCannotShow(t *testing.T) {
	for _, words := range []string{"Alex", "ő", "a\\b"} {
		if _, err := screenCodes(words); err == nil {
			t.Errorf("%q was taken", words)
		}
	}
}
