package sim

import "testing"

// metcalf runs the 6502 code of the generator step by step (lsr/ror/eor on the two bytes).
func metcalf(lo, hi byte) (byte, byte) {
	c := hi & 1
	a := lo>>1 | c<<7
	c = lo & 1
	a ^= hi
	hi = a
	a = a>>1 | c<<7
	a ^= lo
	lo = a
	a ^= hi
	hi = a
	return lo, hi
}

func TestRngMatches6502(t *testing.T) {
	r := Rng{S: 1977}
	s := uint16(1977)
	lo, hi := byte(s), byte(s>>8)
	for i := 0; i < 100000; i++ {
		got := r.Next()
		lo, hi = metcalf(lo, hi)
		if got != lo || r.S != uint16(hi)<<8|uint16(lo) {
			t.Fatalf("step %d: go %04x, 6502 %02x%02x", i, r.S, hi, lo)
		}
	}
}
