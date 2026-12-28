package sim

import "slices"

// Edition is a year the player can choose: its calendar, its things and prices, its news, its words. The
// rules and the size of every table are the same in all of them.
type Edition struct {
	ID          int // in a saved year and in the records; 0 is 2027, the only year of the first versions
	Year        int
	FirstMonday int // the day of the year, 0 is 1 January; no edition is a leap year
	CatNames    [NumCats]string
	Items       []ItemType     // the first NumCommon are the everyday stock, then the grails
	Grails      [NumGrails]int // the grails' places in GrailList, in the order of Items
	Family      []FamilyEvent  // the first NumFixedFamily come every year
	Work        []WorkEvent
	News        []News
	ExpoDays    [3]int // Saturdays in April, July and October
	ExpoThemes  [3]int // a category each
	ExpoNames   [3]string

	// English and Hungarian replace words of the base: a group by its label, or one of its texts by "label/index"
	English   map[string][]string
	Hungarian map[string][]string
}

// Editions are all the years, by their ID.
var Editions = []*Edition{Edition2027, Edition1987, Edition1994, Edition2038}

// FirstWeekday is the weekday of 1 January, 0 Monday.
func (edition *Edition) FirstWeekday() int { return (7 - edition.FirstMonday) % 7 }

// Weekday of a day of the year, 0 Monday.
func (edition *Edition) Weekday(day int) int { return (day + edition.FirstWeekday()) % 7 }

func (edition *Edition) monday(week int) int { return edition.FirstMonday + 7*week }

func (edition *Edition) saturday(week int) int {
	day := edition.monday(week) + 5
	if day > 363 {
		day -= 7
	}
	return day
}

// changedFamily is the family's events of 2027 with other lines, by the event's place.
func changedFamily(lines map[int]string) []FamilyEvent {
	events := slices.Clone(Edition2027.Family)
	for index, line := range lines {
		events[index].Line = line
	}
	return events
}

// changedWork is the work events of 2027 with others in some places.
func changedWork(changes map[int]WorkEvent) []WorkEvent {
	events := slices.Clone(Edition2027.Work)
	for index, event := range changes {
		events[index] = event
	}
	return events
}
