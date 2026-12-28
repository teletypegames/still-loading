package main

import (
	"bufio"
	"fmt"
	"io"
	"os"
	"strconv"
	"strings"

	"stillloading/sl/sim"
)

// play runs a year in the terminal: the garage's commands between events, the event screens' answers after NEXT.
func play(year int, seed uint16, length int) error {
	edition, problem := editionOf(year)
	if problem != nil {
		return problem
	}
	return playIO(edition, seed, length, os.Stdin, os.Stdout)
}

type player struct {
	g    *sim.Game
	in   *bufio.Scanner
	out  io.Writer
	seen int // the small goals already told
}

// editionOf is the edition of a year.
func editionOf(year int) (*sim.Edition, error) {
	for _, edition := range sim.Editions {
		if edition.Year == year {
			return edition, nil
		}
	}
	return nil, fmt.Errorf("no such year: %d", year)
}

func playIO(edition *sim.Edition, seed uint16, length int, in io.Reader, out io.Writer) error {
	if length < 0 || length > 2 {
		return fmt.Errorf("len must be 0, 1 or 2")
	}
	p := &player{g: sim.New(edition, seed, length), in: bufio.NewScanner(in), out: out}
	p.say("STILL LOADING - a %s year, seed %d. type help in the garage.", sim.Lengths[length].Name, seed)
	p.grails()
	for !p.g.Over {
		if !p.garage() {
			return nil
		}
		pd := p.g.Advance()
		for pd != nil && pd.Kind != sim.PkEnd {
			pd = p.answer(pd)
		}
		p.newGoals()
	}
	p.end()
	return nil
}

func (p *player) say(f string, a ...any) { fmt.Fprintf(p.out, f+"\n", a...) }

// ask reads one line split into words; nil at the end of the input.
func (p *player) ask(prompt string) []string {
	fmt.Fprint(p.out, prompt)
	if !p.in.Scan() {
		return nil
	}
	return strings.Fields(strings.ToLower(p.in.Text()))
}

func num(w []string, i int) int {
	if i >= len(w) {
		return -1
	}
	n, err := strconv.Atoi(w[i])
	if err != nil {
		return -1
	}
	return n
}

func in(i, n int) bool { return i >= 0 && i < n }

func (p *player) date(d int) string {
	m := 0
	for m < 11 && sim.MonthStart[m+1] <= d {
		m++
	}
	return fmt.Sprintf("%s %d %s", sim.DayNames[p.g.Edition.Weekday(d)], d-sim.MonthStart[m]+1, sim.MonthNames[m])
}

func (p *player) itemName(t, cond, flags int) string {
	s := p.g.Edition.Items[t].Name
	if flags&sim.FUnknown != 0 {
		s += " (untested)"
	} else {
		s += " " + sim.CondNames[cond]
	}
	if flags&sim.FBoxed != 0 {
		s += " boxed"
	}
	if flags&sim.FKnownFake != 0 {
		s += " FAKE"
	}
	return s
}

func (p *player) status() {
	g := p.g
	p.say("-- %s %d  cash $%d  space %d/%d  rep %d  grails %d/%d  bench %v  stand %v",
		p.date(g.Day), g.Edition.Year, g.Cash, g.SpaceUsed(), g.Cap, g.Rep, g.GrailsOwned(), len(g.Grails), g.BenchBusy, g.Stand)
}

func (p *player) grails() {
	p.say("the grails of %d:", p.g.Edition.Year)
	for _, t := range p.g.Grails {
		p.say("  %s", p.g.Edition.Items[t].Name)
	}
}

const garageHelp = `garage commands:
  n                       next event
  cal                     the next events
  shelf                   your items (index, where, estimate)
  bb                      BidBox auctions
  bid SLOT MAX            bid on an auction
  sell ITEM RESERVE       list an item for a week
  job ITEM JOB [solder]   bench: 0 clean, 1 recap, 2 retrobrite, 3 chips
  stand ITEM              put an item on / off the stand;  book  books it ($15)
  expo ITEM ITEM ...      book the next expo with up to six items ($80)
  call ITEM               ask the collectors about an item
  garage                  extend the garage ($250)
  goals                   the small goals of the year (each: reputation +1)
  grails, trends, q       the year's grails, the market, quit`

// garage reads commands until NEXT; false to quit.
func (p *player) garage() bool {
	g := p.g
	p.status()
	for {
		w := p.ask("garage> ")
		if w == nil {
			return false
		}
		if len(w) == 0 {
			continue
		}
		ok := true
		switch w[0] {
		case "n", "next":
			return true
		case "q", "quit":
			return false
		case "help", "?":
			p.say(garageHelp)
			continue
		case "cal":
			for i, e := range g.Events {
				if i == 8 {
					break
				}
				p.say("  %-14s %s", p.date(e.Day), p.evName(e))
			}
			continue
		case "shelf":
			for i, it := range g.Items {
				if it.Loc != sim.LocNone {
					where := [...]string{"", "shelf", "bench", "bidbox", "expo"}[it.Loc]
					if it.Flags&sim.FStand != 0 {
						where += "+stand"
					}
					p.say("  %2d %-32s %-12s est $%d", i, p.itemName(it.Type, it.Cond, it.Flags), where,
						g.Estimate(it.Type, it.Cond, it.Flags))
				}
			}
			continue
		case "bb":
			for i, l := range g.List {
				if l.Active {
					p.say("  %d %-32s bid $%d ends %s  (%s)  my max $%d", i, p.itemName(l.Type, l.Cond, l.Flags),
						l.Start, p.date(l.End), sim.BidderNames[l.Bot], l.MyBid)
				}
			}
			continue
		case "bid":
			ok = in(num(w, 1), sim.NumListings) && g.Bid(num(w, 1), num(w, 2))
		case "sell":
			ok = in(num(w, 1), sim.MaxItems) && g.Sell(num(w, 1), num(w, 2))
		case "job":
			s := 0
			if len(w) > 3 && w[3] == "solder" {
				s = 2
			}
			ok = in(num(w, 1), sim.MaxItems) && in(num(w, 2), sim.NumJobs) && g.StartJob(num(w, 1), num(w, 2), s)
		case "stand":
			ok = in(num(w, 1), sim.MaxItems) && g.ToggleStand(num(w, 1))
		case "book":
			ok = g.BookStand()
		case "expo":
			var items []int
			for i := 1; i < len(w); i++ {
				if !in(num(w, i), sim.MaxItems) {
					items = nil
					break
				}
				items = append(items, num(w, i))
			}
			ok = len(items) > 0
			ok = ok && g.NextExpo() >= 0 && g.BookExpo(g.NextExpo(), items)
		case "call":
			if !in(num(w, 1), sim.MaxItems) {
				p.say("  which item? (shelf lists them)")
			} else if c := g.CallAbout(num(w, 1)); c >= 0 {
				p.say("  %s will call you back.", sim.Collectors[c].Name)
			} else {
				p.say("  nobody wants that one. yet.")
			}
			continue
		case "garage":
			ok = g.ExtendGarage()
		case "grails":
			p.grails()
			continue
		case "goals":
			p.goals()
			continue
		case "trends":
			for c, t := range g.Trend {
				p.say("  %-9s %d%%", p.g.Edition.CatNames[c], t)
			}
			continue
		default:
			p.say("  ? (help lists the commands)")
			continue
		}
		if ok {
			p.say("  ok.")
			p.status()
		} else {
			p.say("  not possible (cash, room, consent, or a wrong number).")
		}
	}
}

func (p *player) evName(e sim.Event) string {
	switch e.Type {
	case sim.EvMonth:
		return "month end"
	case sim.EvMarket:
		return "flea market"
	case sim.EvExpo:
		return p.g.Edition.ExpoNames[e.A]
	case sim.EvAucEnd, sim.EvGrailAuc:
		return "auction ends"
	case sim.EvSaleEnd:
		return "your sale ends"
	case sim.EvBench:
		return "bench job ready"
	case sim.EvFamily:
		return p.g.Edition.Family[e.A].Title
	case sim.EvWork:
		return p.g.Edition.Work[e.A].Title
	case sim.EvEnd:
		return "new year's eve"
	}
	return "?"
}

// choice asks until the answer is one of the options; the first option on the end of input.
func (p *player) choice(prompt string, opts ...string) string {
	for {
		w := p.ask(prompt + " [" + strings.Join(opts, "/") + "] ")
		if w == nil {
			return opts[0]
		}
		if len(w) > 0 {
			for _, o := range opts {
				if w[0] == o {
					return o
				}
			}
		}
	}
}

// answer shows one event screen and takes its answer; the next screen, or nil.
func (p *player) answer(pd *sim.Pending) *sim.Pending {
	g := p.g
	p.say("")
	p.say("== %s ==", p.date(g.Day))
	switch pd.Kind {
	case sim.PkMonth:
		p.say("month end. in $%d, out $%d, cash $%d.", g.MonthIn, g.MonthOut, g.Cash)
		for g.MustSell() {
			p.say("you are in debt: something has to go, at 60%%.")
			w := p.ask("sell item> ")
			if w == nil || !in(num(w, 0), sim.MaxItems) || !g.ForceSell(num(w, 0)) {
				if g.CheckBankrupt() {
					break
				}
			}
		}
	case sim.PkNews:
		n := p.g.Edition.News[pd.Ev.A]
		p.say(">>> RETRO WIRE <<<")
		for _, l := range n.Lines {
			if l != "" {
				p.say("  %s", l)
			}
		}
	case sim.PkRumour:
		l := g.List[pd.Item]
		p.say("rumour: a grail just went up on BidBox: %s, slot %d, starts at $%d, ends %s.", p.g.Edition.Items[l.Type].Name, pd.Item, l.Start, p.date(l.End))
	case sim.PkClash:
		p.say("two things on the same day:  [a] %s   [b] %s", p.evName(pd.Ev), p.evName(pd.Ev2))
		opts := []string{"a", "b"}
		if pd.Compromise {
			p.say("  [c] the market at dawn, then the family")
			opts = append(opts, "c")
		}
		c := map[string]int{"a": 0, "b": 1, "c": 2}[p.choice("go to", opts...)]
		return g.Choose(pd, c)
	case sim.PkMarket:
		p.market(pd)
	case sim.PkExpo:
		p.say("%s: tickets and tips $%d.", p.g.Edition.ExpoNames[pd.Ev.A], pd.Tickets)
	case sim.PkAucWon:
		p.say("you won %s for $%d (+5%% fee).", p.g.Edition.Items[g.Items[pd.Item].Type].Name, pd.Price)
	case sim.PkAucLast:
		l := g.List[pd.Ev.A]
		p.say("last minute: %s, current $%d by %s.", p.g.Edition.Items[l.Type].Name, pd.Price, sim.BidderNames[l.Bot])
		switch p.choice(fmt.Sprintf("raise +%d, +%d, or let go?", sim.RaiseSteps[0], sim.RaiseSteps[1]), "0", "1", "no") {
		case "0":
			return g.Raise(pd, 0)
		case "1":
			return g.Raise(pd, 1)
		}
		return g.Raise(pd, -1)
	case sim.PkAucLost:
		p.say("outbid.")
	case sim.PkSale:
		if pd.Sold {
			p.say("sold for $%d after the fee.", pd.Price)
		} else {
			p.say("unsold: it is back on the shelf.")
		}
		if pd.Refund {
			p.say("the buyer found out it is fake: money back.")
		}
	case sim.PkBench:
		it := g.Items[pd.Item]
		p.say("bench: %s, now worth about $%d.", p.itemName(it.Type, it.Cond, it.Flags), g.Value(it))
	case sim.PkTrade:
		return p.trade(pd)
	case sim.PkFamily:
		f := p.g.Edition.Family[pd.Ev.A]
		p.say("%s: %s", f.Title, f.Line)
	case sim.PkFamilyReq:
		f := p.g.Edition.Family[pd.Ev.A]
		p.say("%s: %s (it costs $%d)", f.Title, f.Line, f.Cost)
		g.FamilyAnswer(pd, p.choice("yes?", "y", "n") == "y")
	case sim.PkOvertime:
		p.say("work: overtime, +$%d, and the evenings are gone.", sim.OvertimePay)
		g.OvertimeAnswer(p.choice("take it?", "y", "n") == "y")
	case sim.PkDeadline:
		p.say("work: a saturday at the office.")
	case sim.PkForced:
		p.say("in debt: sold at 60%%.")
	}
	return nil
}

func (p *player) market(pd *sim.Pending) {
	g := p.g
	for {
		p.say("flea market. stalls:")
		for k := 0; k < sim.NumStalls; k++ {
			if pd.Open&(1<<k) == 0 {
				continue
			}
			p.say(" %d %s (%s)", k, sim.StallNames[k], sim.StallBlurbs[k])
			if k == sim.StallBoxLady {
				p.say("     mystery boxes, $%d", sim.BoxPrice)
				continue
			}
			for j, s := range pd.Stalls[k] {
				state := [...]string{"", "sold", "final", "insulted"}[s.State]
				p.say("     %d %-32s asks $%d %s", j, p.itemName(s.Type, s.Cond, s.Flags), s.Ask, state)
			}
		}
		w := p.ask("market (h STALL ITEM PCT, buy STALL ITEM, box, leave)> ")
		if w == nil || len(w) == 0 || w[0] == "leave" {
			return
		}
		switch w[0] {
		case "h":
			if !in(num(w, 1), sim.NumStalls) || !in(num(w, 2), 3) || num(w, 3) < 1 || num(w, 3) > 100 {
				p.say("  h STALL ITEM PCT, e.g. h 0 1 70")
				continue
			}
			switch g.Haggle(pd, num(w, 1), num(w, 2), num(w, 3)) {
			case 1:
				p.say("  deal!")
			case 0:
				p.say("  he comes down a bit.")
			default:
				p.say("  no deal.")
			}
		case "buy":
			if !in(num(w, 1), sim.NumStalls) || !in(num(w, 2), 3) || !g.BuyAsk(pd, num(w, 1), num(w, 2)) {
				p.say("  not possible.")
			}
		case "box":
			if g.Box(pd) {
				if pd.BoxResult < 0 {
					p.say("  the box: cables. only cables.")
				} else {
					it := g.Items[pd.BoxResult]
					p.say("  the box: %s!", p.itemName(it.Type, it.Cond, it.Flags))
				}
			} else {
				p.say("  not possible.")
			}
		}
		p.status()
	}
}

func (p *player) trade(pd *sim.Pending) *sim.Pending {
	g := p.g
	for {
		p.say("phone: %s offers %s.", sim.Collectors[pd.Collector].Name, p.itemName(pd.HisType, pd.HisCond, 0))
		if pd.Item >= 0 {
			it := g.Items[pd.Item]
			p.say("  wants your %s", p.itemName(it.Type, it.Cond, it.Flags))
		}
		if pd.CashDiff > 0 {
			p.say("  and pays you $%d", pd.CashDiff)
		} else if pd.CashDiff < 0 {
			p.say("  you pay $%d", -pd.CashDiff)
		}
		opts := []string{"accept", "decline"}
		if !pd.Countered {
			opts = []string{"accept", "counter", "decline"}
		}
		switch p.choice("", opts...) {
		case "accept":
			if g.Accept(pd) {
				p.say("  done.")
				return nil
			}
			p.say("  you cannot take it: cash, room, consent.")
		case "counter":
			if !g.Counter(pd) {
				p.say("  they hung up.")
				return nil
			}
		default:
			return nil
		}
	}
}

func (p *player) end() {
	g := p.g
	p.say("")
	if g.Bankrupt {
		p.say("the money ran out. the year is over.")
	} else {
		p.say("31 december %d. the year is over.", g.Edition.Year)
	}
	p.say("cash $%d, grails %d of %d, score %d.", g.Cash, g.GrailsOwned(), len(g.Grails), g.Score())
}

// The small goals, in the order of their bits.
var goalNames = [sim.NumGoals]string{"sell an item on BidBox", "finish a bench job", "run a stand at a flea market", "show at an expo", "make a deal with a collector"}

func (p *player) goals() {
	for k, n := range goalNames {
		mark := " "
		if p.g.Goals&(1<<k) != 0 {
			mark = "x"
		}
		p.say("  [%s] %s", mark, n)
	}
	p.say("  each one, the first time this year: reputation +1")
}

// newGoals tells about the goals reached since the player last heard.
func (p *player) newGoals() {
	for k, n := range goalNames {
		if p.g.Goals&(1<<k) != 0 && p.seen&(1<<k) == 0 {
			p.say("  GOAL: %s - reputation +1", n)
		}
	}
	p.seen = p.g.Goals
}
