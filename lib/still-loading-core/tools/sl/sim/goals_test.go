package sim

import "testing"

// Every small goal is reached by the careful bot in some year, and each counts once.
func TestGoals(t *testing.T) {
	all := 0
	for seed := uint16(1); seed < 60; seed++ {
		g := New(Edition2027, seed, 1)
		Play(g, Careful, nil)
		all |= g.Goals
		if g.Goals>>NumGoals != 0 {
			t.Fatalf("seed %d: goals %b beyond the five", seed, g.Goals)
		}
	}
	if all != 1<<NumGoals-1 {
		t.Fatalf("the careful bot reaches only goals %b", all)
	}
}
