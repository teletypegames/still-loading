package sim

import (
	"testing"
	"time"
)

// The calendar only goes forward, whatever the weekly ticks add to it.
func TestTheDayNeverStepsBack(t *testing.T) {
	for run := 0; run < 200*len(Editions); run++ {
		edition, seed := Editions[run%len(Editions)], uint16(1+run/len(Editions))
		game := New(edition, seed, 1)
		last := game.Day
		Play(game, Careful, func(game *Game) {
			if game.Day < last {
				t.Errorf("%d, seed %d: day %d comes after day %d", edition.Year, seed, game.Day, last)
			}
			last = game.Day
		})
	}
}

// The editions keep the sizes the tables of the 6502 have, and their calendar is that of their year.
func TestEditions(t *testing.T) {
	for id, edition := range Editions {
		if edition.ID != id {
			t.Errorf("%d has the id %d in place %d", edition.Year, edition.ID, id)
		}
		first := time.Date(edition.Year, time.January, 1, 0, 0, 0, 0, time.UTC)
		if weekday := (int(first.Weekday()) + 6) % 7; edition.FirstWeekday() != weekday {
			t.Errorf("%d: 1 January is weekday %d, not %d", edition.Year, weekday, edition.FirstWeekday())
		}
		if first.AddDate(1, 0, -1).YearDay() != 365 {
			t.Errorf("%d is a leap year", edition.Year)
		}
		if len(edition.Items) != NumCommon+NumGrails || len(edition.Family) != len(Edition2027.Family) ||
			len(edition.Work) != len(Edition2027.Work) || len(edition.News) != len(Edition2027.News) {
			t.Errorf("%d: a table is not as long as in 2027", edition.Year)
		}
		for _, day := range edition.ExpoDays {
			if edition.Weekday(day) != 5 {
				t.Errorf("%d: the expo of day %d is not on a Saturday", edition.Year, day)
			}
		}
		for place, grail := range edition.Grails {
			item := edition.Items[NumCommon+place]
			if !item.Grail || item.Name != GrailList[grail].Name {
				t.Errorf("%d: grail %d is %q, the showcase says %q", edition.Year, place, item.Name, GrailList[grail].Name)
			}
		}
	}
}
