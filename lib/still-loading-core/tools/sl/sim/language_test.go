package sim

import "testing"

// rowsStay names the groups whose texts are followed by something in a fixed column: a translation
// keeps the length of the English words.
var rowsStay = []string{
	"txt_hg_item", "txt_hg_cond", "txt_hg_asks", "txt_hg_est", "txt_hg_full", "txt_hg_less", "txt_hg_offer",
	"txt_ex_tickets", "txt_ex_rep", "txt_au_cur", "txt_au_max", "txt_ti_loading", "txt_ti_still",
}

func TestTranslationKeepsTheColumns(t *testing.T) {
	for _, edition := range Editions {
		languages, problem := edition.Languages()
		if problem != nil {
			t.Fatal(problem)
		}
		words := map[string]string{}
		for _, group := range languages[0].Groups {
			words[group.Label] = group.Words[0]
		}
		for _, group := range languages[1].Groups {
			for _, label := range rowsStay {
				if group.Label == label && Columns(group.Words[0]) != Columns(words[label]) {
					t.Errorf("%d %s: %q is not as long as %q", edition.Year, label, group.Words[0], words[label])
				}
			}
		}
	}
}
