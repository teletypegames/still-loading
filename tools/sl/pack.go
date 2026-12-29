package main

import (
	"fmt"
	"slices"
)

// Packed texts: a byte below FirstToken is a screen code (Newline starts the next row), a byte from
// FirstToken on is an entry of the pair table: two bytes, each of them a code or a token again.
// Zero ends a text. print_zt in core/base/text.asm reads them.
const (
	FirstToken = FirstAccent + NumAccents
	Newline    = 0xff
	MaxTokens  = Newline - FirstToken
)

// The game's character set is the ROM's lower and upper case one: a-z from 1, A-Z from FirstCapital on.
// accents are its Hungarian letters (gfx/accents.asm), from FirstAccent on; the marks after them are
// for the 6502 code only, so their codes may be tokens in a packed text.
const (
	FirstCapital = 0x41
	FirstAccent  = 0x5b
	accents      = "áéíóöőúüűÁÉÍÓÖŐÚÜŰ"
	NumAccents   = 18
	BallMark     = FirstAccent + NumAccents
	IronMark     = BallMark + 1
	ArrowUp      = IronMark + 1 // two characters each
	ArrowDown    = ArrowUp + 2
)

// screenCodes turns a text into screen codes.
func screenCodes(text string) ([]byte, error) {
	var codes []byte
	for _, char := range text {
		accent := slices.Index([]rune(accents), char)
		switch {
		case accent >= 0:
			codes = append(codes, byte(FirstAccent+accent))
		case char == '\n':
			codes = append(codes, Newline)
		case char >= 'a' && char <= 'z':
			codes = append(codes, byte(char-'a'+1))
		case char >= 'A' && char <= 'Z':
			codes = append(codes, byte(char-'A'+FirstCapital))
		case char == '[':
			codes = append(codes, 0x1b)
		case char == ']':
			codes = append(codes, 0x1d)
		case char == '^':
			codes = append(codes, 0x1e)
		case char >= ' ' && char <= '?':
			codes = append(codes, byte(char))
		default:
			return nil, fmt.Errorf("%q has a character the screen cannot show (%q)", text, char)
		}
	}
	return codes, nil
}

type pair [2]byte

func (first pair) before(second pair) bool {
	return first[0] < second[0] || first[0] == second[0] && first[1] < second[1]
}

// countPairs counts the pairs that a replacement would hit (in "aaa" the pair "aa" is there once).
func countPairs(texts [][]byte) map[pair]int {
	counts := map[pair]int{}
	for _, text := range texts {
		last := map[pair]int{}
		for index := 0; index+1 < len(text); index++ {
			candidate := pair{text[index], text[index+1]}
			if at, seen := last[candidate]; seen && at == index-1 {
				continue
			}
			last[candidate] = index
			counts[candidate]++
		}
	}
	return counts
}

func replacePair(text []byte, candidate pair, token byte) []byte {
	var out []byte
	for index := 0; index < len(text); index++ {
		if index+1 < len(text) && text[index] == candidate[0] && text[index+1] == candidate[1] {
			out = append(out, token)
			index++
			continue
		}
		out = append(out, text[index])
	}
	return out
}

// packTexts packs the texts together: the most frequent pair of bytes becomes a token, again and again.
func packTexts(texts [][]byte) ([][]byte, []pair) {
	packed := append([][]byte{}, texts...)
	var table []pair
	for len(table) < MaxTokens {
		var best pair
		bestCount := 0
		for candidate, count := range countPairs(packed) {
			if count > bestCount || count == bestCount && candidate.before(best) {
				best, bestCount = candidate, count
			}
		}
		if bestCount < 3 { // a table entry takes two bytes
			break
		}
		token := byte(FirstToken + len(table))
		table = append(table, best)
		for index := range packed {
			packed[index] = replacePair(packed[index], best, token)
		}
	}
	return packed, table
}

// unpackText is what print_zt does.
func unpackText(packed []byte, table []pair) []byte {
	var codes []byte
	for _, code := range packed {
		if code < FirstToken || code == Newline {
			codes = append(codes, code)
			continue
		}
		candidate := table[code-FirstToken]
		codes = append(codes, unpackText(candidate[:], table)...)
	}
	return codes
}
