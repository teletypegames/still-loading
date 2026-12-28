package sim

// Rng is the xorshift16 generator (shifts 7, 9, 8). The 6502 runs the same steps, so the same
// seed gives the same year on both.
type Rng struct {
	S uint16
}

// Next steps the generator and returns its low byte.
func (r *Rng) Next() byte {
	x := r.S
	x ^= x << 7
	x ^= x >> 9
	x ^= x << 8
	r.S = x
	return byte(x)
}

// N returns 0..n-1 for n in 1..256: the next byte scaled by n.
func (r *Rng) N(n int) int {
	return (int(r.Next()) * n) >> 8
}

// Pct is the integer part of v*p/100, the way the 6502 computes it (24-bit product, 16-bit result).
func Pct(v, p int) int {
	if v < 0 {
		return -Pct(-v, p)
	}
	return (v * p) / 100
}
