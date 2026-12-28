package sim

import "testing"

// The calendar only goes forward, whatever the weekly ticks add to it.
func TestTheDayNeverStepsBack(t *testing.T) {
	for seed := uint16(1); seed < 200; seed++ {
		game := New(seed, 1)
		last := game.Day
		Play(game, Careful, func(game *Game) {
			if game.Day < last {
				t.Errorf("seed %d: day %d comes after day %d", seed, game.Day, last)
			}
			last = game.Day
		})
	}
}
