package main

import (
	"fmt"

	"stillloading/sl/sim"
)

// yearTable is a table of numbers an edition has its own of. The program reaches it by its place in the
// language file, so the tables come in the same order and size in every edition.
type yearTable struct {
	label  string
	values []int
	words  bool // two bytes each: label_lo, label_hi
}

func (table yearTable) size() int {
	if table.words {
		return 2 * len(table.values)
	}
	return len(table.values)
}

// yearTables lists the numbers of an edition.
func yearTables(edition *sim.Edition) []yearTable {
	var categories, sizes, prices []int
	for _, item := range edition.Items {
		categories = append(categories, item.Cat)
		sizes = append(sizes, item.Size)
		prices = append(prices, item.Base)
	}
	var members, kinds, costs []int
	for _, event := range edition.Family {
		members = append(members, event.Member)
		kinds = append(kinds, event.Kind)
		costs = append(costs, event.Cost)
	}
	var workKinds []int
	for _, event := range edition.Work {
		workKinds = append(workKinds, event.Kind)
	}
	var effects, subjects, changes []int
	for _, news := range edition.News {
		effects = append(effects, news.Effect)
		subjects = append(subjects, news.A)
		changes = append(changes, news.B)
	}
	return []yearTable{
		{"year_edition", []int{edition.ID}, false},
		{"first_monday", []int{edition.FirstMonday}, false},
		{"first_saturday", []int{edition.FirstMonday + 5}, false},
		{"first_weekday", []int{edition.FirstWeekday()}, false},
		{"item_cat", categories, false},
		{"item_size", sizes, false},
		{"item_base", prices, true},
		{"grail_number", edition.Grails[:], false},
		{"fam_member", members, false},
		{"fam_kind", kinds, false},
		{"fam_cost", costs, true},
		{"work_kind", workKinds, false},
		{"news_effect", effects, false},
		{"news_a", subjects, false},
		{"news_b", changes, false},
		{"expo_day", edition.ExpoDays[:], true},
		{"expo_theme", edition.ExpoThemes[:], false},
	}
}

// yearTables writes the numbers of an edition, without labels: yearPlaces names them.
func (a *asm) yearTables(edition *sim.Edition) {
	for index, news := range edition.News {
		if news.Real && (news.Effect == sim.NewsFakes || news.B < 0) {
			a.errs = append(a.errs, fmt.Sprintf("%d: news %d names a real company and has a negative effect", edition.Year, index))
		}
	}
	for _, table := range yearTables(edition) {
		if !table.words {
			a.bytes("", table.values)
			continue
		}
		var low, high []int
		for _, value := range table.values {
			low = append(low, value&0xff)
			high = append(high, value>>8&0xff)
		}
		a.bytes("", low)
		a.bytes("", high)
	}
}

// yearPlaces names the tables from year_tables on.
func (a *asm) yearPlaces(edition *sim.Edition) {
	place := 0
	for _, table := range yearTables(edition) {
		if table.words {
			a.f("%s_lo = year_tables + %d", table.label, place)
			a.f("%s_hi = year_tables + %d", table.label, place+len(table.values))
		} else {
			a.f("%s = year_tables + %d", table.label, place)
		}
		place += table.size()
	}
}
