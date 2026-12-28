package main

import "fmt"

// Packed texts: a byte below FirstToken is a screen code (Newline starts the next row), a byte from
// FirstToken on is an entry of the pair table: two bytes, each of them a code or a token again.
// Zero ends a text. print_zt in core/text.asm reads them.
const (
	FirstToken = 0x40
	Newline    = 0xff
	MaxTokens  = Newline - FirstToken
)

// screenCodes turns a text into screen codes.
func screenCodes(text string) ([]byte, error) {
	var codes []byte
	for _, char := range text {
		switch {
		case char == '\n':
			codes = append(codes, Newline)
		case char >= 'a' && char <= 'z':
			codes = append(codes, byte(char-'a'+1))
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

func (p pair) before(other pair) bool {
	return p[0] < other[0] || p[0] == other[0] && p[1] < other[1]
}

// countPairs counts the pairs that a replacement would hit (in "aaa" the pair "aa" is there once).
func countPairs(texts [][]byte) map[pair]int {
	counts := map[pair]int{}
	for _, text := range texts {
		last := map[pair]int{}
		for i := 0; i+1 < len(text); i++ {
			p := pair{text[i], text[i+1]}
			if at, seen := last[p]; seen && at == i-1 {
				continue
			}
			last[p] = i
			counts[p]++
		}
	}
	return counts
}

func replacePair(text []byte, p pair, token byte) []byte {
	var out []byte
	for i := 0; i < len(text); i++ {
		if i+1 < len(text) && text[i] == p[0] && text[i+1] == p[1] {
			out = append(out, token)
			i++
			continue
		}
		out = append(out, text[i])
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
		for p, count := range countPairs(packed) {
			if count > bestCount || count == bestCount && p.before(best) {
				best, bestCount = p, count
			}
		}
		if bestCount < 3 { // a table entry takes two bytes
			break
		}
		token := byte(FirstToken + len(table))
		table = append(table, best)
		for i := range packed {
			packed[i] = replacePair(packed[i], best, token)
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
		p := table[code-FirstToken]
		codes = append(codes, unpackText(p[:], table)...)
	}
	return codes
}
