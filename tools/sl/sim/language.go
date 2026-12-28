package sim

import (
	"fmt"
	"slices"
	"unicode/utf8"
)

// TextKind is how the 6502 code reaches a group of texts in a language file.
type TextKind int

// The kinds of a group.
const (
	SingleText TextKind = iota // one text: the label is the place of its address
	TableText                  // texts picked by a number: Label_lo and Label_hi
	LineText                   // rows that follow each other: the label is the place of the first one's address
)

// Widths of a screen's texts, in columns.
const (
	RowWidth  = 38 // a screen's own words
	LineWidth = 36 // a whole line, two columns of margin
)

// TextGroup is a label of the language file and the words it names. Width is the longest row that fits.
type TextGroup struct {
	Label string
	Kind  TextKind
	Width int
	Words []string
}

// Language is a file of texts on the disk. The groups are the same in every language, in the same order.
type Language struct {
	Name       string // the file's name
	MonthFirst bool   // "mar 14 sat" instead of "sat 14 mar"
	Groups     []TextGroup
}

// column collects one text of every entry of a content table.
func column[Entry any](entries []Entry, text func(Entry) string) []string {
	var words []string
	for _, entry := range entries {
		words = append(words, text(entry))
	}
	return words
}

// EnglishTexts is the base language: every other one translates its groups.
func EnglishTexts() Language {
	groups := []TextGroup{
		{"item_name", TableText, 18, column(Items, func(item ItemType) string { return item.Name })},
		{"tx_cond", TableText, 5, CondNames[:]},
		{"tx_cat", TableText, 8, CatNames[:]},
		{"tx_coll", TableText, 14, column(Collectors, func(collector Collector) string { return collector.Name })},
		{"tx_collint", TableText, 18, column(Collectors, func(collector Collector) string { return collector.Interest })},
		{"tx_fam", TableText, 24, column(Family, func(event FamilyEvent) string { return event.Title })},
		{"tx_famline", TableText, LineWidth, column(Family, func(event FamilyEvent) string { return event.Line })},
		{"tx_work", TableText, 24, column(Work, func(event WorkEvent) string { return event.Title })},
		{"tx_workline", TableText, LineWidth, column(Work, func(event WorkEvent) string { return event.Line })},
		{"tx_news1", TableText, 30, column(NewsList, func(news News) string { return news.Lines[0] })},
		{"tx_news2", TableText, 30, column(NewsList, func(news News) string { return news.Lines[1] })},
		{"tx_news3", TableText, 30, column(NewsList, func(news News) string { return news.Lines[2] })},
		{"tx_newstag", TableText, 12, column(NewsList, func(news News) string { return news.Tag })},
		{"tx_expo", TableText, 20, ExpoNames[:]},
		{"tx_stall", TableText, 14, StallNames[:]},
		{"tx_stallblurb", TableText, 16, StallBlurbs[:]},
		{"tx_job", TableText, 14, JobNames[:]},
		{"tx_bidder", TableText, 13, BidderNames[:]},
		{"tx_bidderblurb", TableText, 18, BidderBlurbs[:]},
		{"tx_len", TableText, 6, column(Lengths[:], func(length Length) string { return length.Name })},
		{"tx_month", TableText, 3, MonthNames[:]},
		{"tx_day", TableText, 3, DayNames[:]},
	}
	for _, text := range ScreenTexts {
		groups = append(groups, TextGroup{text.Label, SingleText, RowWidth, []string{text.Words}})
	}
	for _, table := range ScreenTables {
		groups = append(groups, TextGroup{table.Name, TableText, RowWidth, table.Words})
	}
	groups = append(groups,
		TextGroup{"story_text", LineText, RowWidth, StoryLines},
		TextGroup{"credits_text", LineText, RowWidth, CreditsLines})
	return Language{Name: "english", Groups: groups}
}

// HungarianTexts is the Hungarian file: the English groups with their translations.
func HungarianTexts() (Language, error) {
	language := Language{Name: "magyar", MonthFirst: true}
	used := map[string]bool{}
	for _, group := range EnglishTexts().Groups {
		words, found := hungarian[group.Label]
		if !found {
			return language, fmt.Errorf("magyar: %s is not translated", group.Label)
		}
		if group.Kind != LineText && len(words) != len(group.Words) {
			return language, fmt.Errorf("magyar: %s has %d texts, not %d", group.Label, len(words), len(group.Words))
		}
		used[group.Label] = true
		group.Words = slices.Clone(words)
		language.Groups = append(language.Groups, group)
	}
	for label := range hungarian {
		if !used[label] {
			return language, fmt.Errorf("magyar: %s is in no screen", label)
		}
	}
	return language, nil
}

// Columns is how many columns a row takes.
func Columns(row string) int { return utf8.RuneCountInString(row) }
