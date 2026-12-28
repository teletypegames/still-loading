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
	TextRows  = 20 // a page of rows (LineText), above its "back"
)

// TextGroup is a label of the language file and the words it names. Width is the longest row that fits.
type TextGroup struct {
	Label string
	Kind  TextKind
	Width int
	Words []string
}

// Language is a file of texts on the disk, a language's words for an edition. The groups are the same in every
// file, in the same order.
type Language struct {
	Name       string // the file's name
	Edition    *Edition
	MonthFirst bool // "mar 14 sat" instead of "sat 14 mar"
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

// fileName is a language's name; the editions after 2027's add the year's last two digits.
func (edition *Edition) fileName(language string) string {
	if edition.ID == 0 {
		return language
	}
	return fmt.Sprintf("%s%02d", language, edition.Year%100)
}

// replaceWords puts an edition's words in the place of the base's: whole groups, or single texts of them.
func replaceWords(language *Language, changes map[string][]string) error {
	used := 0
	for index := range language.Groups {
		group := &language.Groups[index]
		if words, found := changes[group.Label]; found {
			if group.Kind != LineText && len(words) != len(group.Words) {
				return fmt.Errorf("%s: %s has %d texts, not %d", language.Name, group.Label, len(words), len(group.Words))
			}
			group.Words = slices.Clone(words)
			used++
		}
		for place := range group.Words {
			if words, found := changes[fmt.Sprintf("%s/%d", group.Label, place)]; found {
				group.Words = slices.Clone(group.Words)
				group.Words[place] = words[0]
				used++
			}
		}
	}
	if used != len(changes) {
		return fmt.Errorf("%s: %d changed texts are in no screen", language.Name, len(changes)-used)
	}
	return nil
}

// Languages are an edition's files: English, Hungarian.
func (edition *Edition) Languages() ([]Language, error) {
	english, problem := edition.EnglishTexts()
	if problem != nil {
		return nil, problem
	}
	hungarian, problem := edition.HungarianTexts()
	return []Language{english, hungarian}, problem
}

// EnglishTexts is the base language: every other one translates its groups.
// EnglishTexts is the English file: the base's words with the edition's own in their places.
func (edition *Edition) EnglishTexts() (Language, error) {
	groups := []TextGroup{
		{"item_name", TableText, 18, column(edition.Items, func(item ItemType) string { return item.Name })},
		{"tx_cond", TableText, 5, CondNames[:]},
		{"tx_cat", TableText, 8, edition.CatNames[:]},
		{"tx_coll", TableText, 14, column(Collectors, func(collector Collector) string { return collector.Name })},
		{"tx_collint", TableText, 18, column(Collectors, func(collector Collector) string { return collector.Interest })},
		{"tx_fam", TableText, 24, column(edition.Family, func(event FamilyEvent) string { return event.Title })},
		{"tx_famline", TableText, LineWidth, column(edition.Family, func(event FamilyEvent) string { return event.Line })},
		{"tx_work", TableText, 24, column(edition.Work, func(event WorkEvent) string { return event.Title })},
		{"tx_workline", TableText, LineWidth, column(edition.Work, func(event WorkEvent) string { return event.Line })},
		{"tx_news1", TableText, 30, column(edition.News, func(news News) string { return news.Lines[0] })},
		{"tx_news2", TableText, 30, column(edition.News, func(news News) string { return news.Lines[1] })},
		{"tx_news3", TableText, 30, column(edition.News, func(news News) string { return news.Lines[2] })},
		{"tx_newstag", TableText, 12, column(edition.News, func(news News) string { return news.Tag })},
		{"tx_expo", TableText, 20, edition.ExpoNames[:]},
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
	language := Language{Name: edition.fileName("english"), Edition: edition, Groups: groups}
	return language, replaceWords(&language, edition.English)
}

// HungarianTexts is the Hungarian file: the English groups with their translations. A group an edition has other
// English words for needs other Hungarian ones too.
func (edition *Edition) HungarianTexts() (Language, error) {
	language := Language{Name: edition.fileName("magyar"), Edition: edition, MonthFirst: true}
	english, problem := edition.EnglishTexts()
	if problem != nil {
		return language, problem
	}
	base, problem := Edition2027.EnglishTexts()
	if problem != nil {
		return language, problem
	}
	used := map[string]bool{}
	for index, group := range english.Groups {
		words, found := hungarian[group.Label]
		if !found {
			return language, fmt.Errorf("magyar: %s is not translated", group.Label)
		}
		if group.Kind != LineText && len(words) != len(group.Words) {
			return language, fmt.Errorf("magyar: %s has %d texts, not %d", group.Label, len(words), len(group.Words))
		}
		_, whole := edition.Hungarian[group.Label]
		for place, word := range group.Words {
			_, single := edition.Hungarian[fmt.Sprintf("%s/%d", group.Label, place)]
			if !whole && !single && (place >= len(base.Groups[index].Words) || word != base.Groups[index].Words[place]) {
				return language, fmt.Errorf("%s: %s %d (%q) is the edition's own, its translation is not there", language.Name, group.Label, place, word)
			}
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
	return language, replaceWords(&language, edition.Hungarian)
}

// Columns is how many columns a row takes.
func Columns(row string) int { return utf8.RuneCountInString(row) }
