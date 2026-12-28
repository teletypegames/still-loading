package sim

// Item flags.
const (
	FBoxed     = 1
	FUnknown   = 2
	FFake      = 4
	FKnownFake = 8
	FStand     = 16
	FBargain   = 32 // a listing with a suspiciously low start
)

// Where an owned item is.
const (
	LocNone   = 0
	LocShelf  = 1
	LocBench  = 2
	LocListed = 3
	LocExpo   = 4
)

// Event types, in the order of the 6502 dispatch table.
const (
	EvNone = iota
	EvMonth
	EvMarket
	EvExpo
	EvAucEnd
	EvSaleEnd
	EvBench
	EvTrade
	EvNews
	EvFamily
	EvWork
	EvGrailAuc
	EvEnd
)

// The small goals of a year: each one, the first time, is worth a point of reputation.
const (
	GoalSale  = 1 << iota // an item sold on BidBox
	GoalFix               // a bench job done
	GoalStand             // a stand at a flea market
	GoalExpo              // a booth at an expo
	GoalTrade             // a deal with a collector
	NumGoals  = 5
)

// MaxEvents is the size of the event queue.
const MaxEvents = 128

// TradeGrail marks a trade's B as a grail offer (B-TradeGrail is the grail's item type index
// among the grails).
const TradeGrail = 128

// Inst is one owned item.
type Inst struct {
	Type, Cond, Flags, Loc int
	Paid                   int
	Reserve                int // the lowest price while it is on BidBox
}

// Listing is one auction on BidBox.
type Listing struct {
	Active            bool
	Type, Cond, Flags int
	Start, End, MyBid int
	Bot               int
}

// Event is one entry of the calendar.
type Event struct {
	Day, Type, A, B int
}

// Game is the whole state of a year.
type Game struct {
	Edition    *Edition
	R          Rng
	Len        int
	Day        int
	NextMonday int
	Cash       int
	Rep        int
	Cap        int
	Trend      [NumCats]int
	FakeWeeks  int
	Items      [MaxItems]Inst
	List       [NumListings]Listing
	Events     []Event
	Hist       int // the last three family events, bit 0 the latest: 1 = there
	Alex       int // 0 supportive, 1 strained
	Lili       int // 0 curious, 1 helps, 2 companion, 3 bored
	Grails     []int
	Contacted  int // bit per grail slot: Janos has called about it after an expo
	Stand      bool
	ExpoBooked [3]bool
	BenchBusy  bool
	Goals      int // bit per small goal reached this year (GoalSale, ...)
	MonthIn    int
	MonthOut   int
	Over       bool
	Bankrupt   bool

	// statistics for slsim
	Cov       [NumCov]int // how often each rare branch ran (the self-test picks its years by it)
	Decisions int
	Clashes   int
	Attended  int
	Missed    int
}

// The rare branches the self-test years should run on the 6502 too.
const (
	CovTrendHigh = iota
	CovTrendLow
	CovNewsCash
	CovNewsMarket
	CovNewsFakes
	CovDawnLate
	CovDawnThere
	CovBoxJunk
	CovBoxFind
	CovStandSold
	CovStandBack
	CovSaleRefund
	CovSaleUnsold
	CovWinFail
	CovRaiseWin
	CovRaiseLose
	CovInsult
	CovFinal
	CovHaggleBuy
	CovFakeFound
	CovRecapDown
	CovTradeGrail
	CovTradeSell
	CovTradeSwap
	CovCounter
	CovForceSell
	CovGarage
	CovRumour
	CovMissedExpo
	CovDeadline
	NumCov
)

// New starts a year of an edition from a seed (not 0) and a length (0 short, 1 normal, 2 long).
func New(edition *Edition, seed uint16, length int) *Game {
	if seed == 0 {
		seed = 1
	}
	g := &Game{Edition: edition, R: Rng{S: seed}, Len: length, NextMonday: edition.FirstMonday, Cash: StartCash, Cap: SpaceStart, Hist: 7}
	for c := range g.Trend {
		g.Trend[c] = 100
	}
	g.Items[0] = Inst{Type: 1, Cond: 3, Loc: LocShelf}
	L := Lengths[length]

	for len(g.Grails) < L.Grails {
		x := NumCommon + g.R.N(NumGrails)
		dup := false
		for _, y := range g.Grails {
			if y == x {
				dup = true
			}
		}
		if !dup {
			g.Grails = append(g.Grails, x)
		}
	}

	for m := 0; m < 12; m++ {
		g.Push(Event{MonthStart[m+1] - 1, EvMonth, m, 0})
	}
	for e := 0; e < 3; e++ {
		g.Push(Event{g.Edition.ExpoDays[e], EvExpo, e, 0})
	}
	for w := 0; w < 52; w++ {
		d := g.Edition.saturday(w)
		if d == g.Edition.ExpoDays[0] || d == g.Edition.ExpoDays[1] || d == g.Edition.ExpoDays[2] {
			continue
		}
		if int(g.R.Next()) < L.Market {
			g.Push(Event{d, EvMarket, 0, 0})
		}
	}

	g.Push(Event{g.Edition.saturday(g.R.N(52)), EvFamily, 0, 0})
	g.Push(Event{g.Edition.saturday(g.R.N(52)), EvFamily, 1, 0})
	g.Push(Event{g.Edition.saturday(g.R.N(52)), EvFamily, 2, 0})
	g.Push(Event{g.Edition.saturday(26 + g.R.N(8)), EvFamily, 3, 0})
	g.Push(Event{357, EvFamily, 4, 0})
	for k := 0; k < L.Family; k++ {
		f := NumFixedFamily + g.R.N(len(g.Edition.Family)-NumFixedFamily)
		var d int
		if g.Edition.Family[f].Kind == FamRequest {
			d = g.Edition.saturday(g.R.N(52)) + 1
		} else {
			d = g.clashDay()
		}
		g.Push(Event{d, EvFamily, f, 0})
	}
	for k := 0; k < L.Work; k++ {
		w := g.R.N(len(g.Edition.Work))
		var d int
		if g.Edition.Work[w].Kind == WorkOvertime {
			d = g.Edition.monday(g.R.N(52)) + 1 + g.R.N(3)
		} else {
			d = g.clashDay()
		}
		g.Push(Event{d, EvWork, w, 0})
	}
	start := g.R.N(len(g.Edition.News))
	for k := 0; k < L.NewsN; k++ {
		id := (start + k*7) % len(g.Edition.News)
		d := 5 + g.R.N(250) + g.R.N(105)
		g.Push(Event{d, EvNews, id, 0})
	}
	for gi := range g.Grails {
		for a := 0; a < L.Appears; a++ {
			kind := g.R.N(3)
			d := 20 + g.R.N(200) + g.R.N(140)
			switch kind {
			case 1:
				if g.rumour(d, gi) {
					continue
				}
				g.Push(Event{d, EvGrailAuc, gi, 0})
			case 2:
				g.Push(Event{d, EvTrade, CollectorJanos, TradeGrail + gi})
			default:
				g.Push(Event{d, EvGrailAuc, gi, 0})
			}
		}
	}
	g.Push(Event{364, EvEnd, 0, 0})
	for i := range g.List {
		g.newListing(i)
	}
	return g
}

// clashDay is a Saturday: half the time one with a flea market on it.
func (g *Game) clashDay() int {
	if g.R.N(2) == 0 {
		n := 0
		for _, e := range g.Events {
			if e.Type == EvMarket {
				n++
			}
		}
		if n > 0 {
			k := g.R.N(n)
			for _, e := range g.Events {
				if e.Type == EvMarket {
					if k == 0 {
						return e.Day
					}
					k--
				}
			}
		}
	}
	return g.Edition.saturday(g.R.N(52))
}

// rumour attaches a grail to the first free flea market on or after day d.
func (g *Game) rumour(d, gi int) bool {
	for i := range g.Events {
		e := &g.Events[i]
		if e.Type == EvMarket && e.Day >= d && e.B == 0 {
			e.B = gi + 1
			return true
		}
	}
	return false
}

// Push inserts an event after every event of the same day or earlier.
func (g *Game) Push(e Event) {
	if len(g.Events) >= MaxEvents || e.Day > 364 {
		return
	}
	i := len(g.Events)
	for i > 0 && g.Events[i-1].Day > e.Day {
		i--
	}
	g.Events = append(g.Events, Event{})
	copy(g.Events[i+1:], g.Events[i:])
	g.Events[i] = e
}

// Month of a day, 0-11.
func Month(d int) int {
	m := 0
	for d >= MonthStart[m+1] {
		m++
	}
	return m
}

// ---- values ----

func (g *Game) value(t, cond, flags int, fake bool) int {
	v := Pct(g.Edition.Items[t].Base, CondPct[cond])
	if flags&FBoxed != 0 {
		v += v >> 1
	}
	v = Pct(v, g.Trend[g.Edition.Items[t].Cat])
	if fake {
		v /= 10
	}
	return v
}

// Value is what an item is really worth today.
func (g *Game) Value(it Inst) int {
	return g.value(it.Type, it.Cond, it.Flags, it.Flags&FFake != 0)
}

// Estimate is what the player believes it is worth: an unknown condition counts as fair, a fake
// only once it is found out.
func (g *Game) Estimate(t, cond, flags int) int {
	if flags&FUnknown != 0 {
		cond = 2
	}
	return g.value(t, cond, flags, flags&FKnownFake != 0)
}

// Band is the shown estimate range; reputation narrows it.
func (g *Game) Band(est int) (int, int) {
	return Pct(est, 85+2*g.Rep), Pct(est, 115-2*g.Rep)
}

// SpaceUsed counts every owned item, wherever it is.
func (g *Game) SpaceUsed() int {
	n := 0
	for _, it := range g.Items {
		if it.Loc != LocNone {
			n += g.Edition.Items[it.Type].Size
		}
	}
	return n
}

func (g *Game) freeSlot() int {
	for i, it := range g.Items {
		if it.Loc == LocNone {
			return i
		}
	}
	return -1
}

// Fits tells whether an item of type t has room in the garage and in the list.
func (g *Game) Fits(t int) bool {
	return g.freeSlot() >= 0 && g.SpaceUsed()+g.Edition.Items[t].Size <= g.Cap
}

func (g *Game) add(t, cond, flags, paid int) int {
	i := g.freeSlot()
	if i < 0 {
		return -1
	}
	g.Items[i] = Inst{Type: t, Cond: cond, Flags: flags &^ (FStand | FBargain), Loc: LocShelf, Paid: paid}
	return i
}

func (g *Game) spend(n int) {
	g.Cash -= n
	g.MonthOut += n
}

func (g *Game) earn(n int) {
	g.Cash += n
	g.MonthIn += n
}

// Consent: Alex agrees to a big buy when you were there for at least two of the last three
// family events.
func (g *Game) Consent() bool {
	n := 0
	for b := 0; b < 3; b++ {
		if g.Hist&(1<<b) != 0 {
			n++
		}
	}
	return n >= 2
}

// CanPay tells whether a buy of n is allowed: enough cash, and consent above the limit.
func (g *Game) CanPay(n int) bool {
	return n <= g.Cash && (n <= ConsentLimit || g.Consent())
}

// GrailsOwned counts the year's grails on the shelf (or anywhere owned).
func (g *Game) GrailsOwned() int {
	n := 0
	for _, t := range g.Grails {
		for _, it := range g.Items {
			if it.Loc != LocNone && it.Type == t {
				n++
				break
			}
		}
	}
	return n
}

// Score is cash, the collection's value, and the grail bonuses.
func (g *Game) Score() int {
	s := g.Cash
	for _, it := range g.Items {
		if it.Loc != LocNone {
			s += g.Value(it)
		}
	}
	n := g.GrailsOwned()
	s += n * GrailBonus
	if n == len(g.Grails) {
		s += AllGrailBonus
	}
	return s
}

// ---- the week ----

func (g *Game) weekTick(day int) {
	for c := range g.Trend {
		t := g.Trend[c]
		d := int(int8(100-t) >> 3)
		t += d + g.R.N(5) - 2
		if t < 50 {
			t = 50
		}
		if t > 200 {
			t = 200
		}
		g.Trend[c] = t
	}
	if g.FakeWeeks > 0 {
		g.FakeWeeks--
	}
	for i := range g.List {
		l := &g.List[i]
		if l.Active && l.MyBid == 0 && l.End < day {
			l.Active = false
		}
		if !l.Active {
			g.newListing(i)
		}
	}
	if g.R.N(100) < 30+5*g.Rep {
		c := g.R.N(len(Collectors))
		if Collectors[c].MinRep > g.Rep {
			c = 0
		}
		g.Push(Event{day + g.R.N(5), EvTrade, c, 0})
	}
}

func (g *Game) randomType(mask int) int {
	for {
		t := g.R.N(NumCommon)
		if mask&(1<<g.Edition.Items[t].Cat) != 0 {
			return t
		}
	}
}

func (g *Game) fakeChance() int {
	if g.FakeWeeks > 0 {
		return 25
	}
	return 10
}

func (g *Game) newListing(i int) {
	l := Listing{Active: true}
	l.Type = g.randomType(0xff)
	l.Cond = g.R.N(5)
	if g.R.N(100) < 25 {
		l.Flags |= FUnknown
	}
	if g.R.N(100) < 15 {
		l.Flags |= FBoxed
	}
	if g.R.N(100) < g.fakeChance() {
		l.Flags |= FFake
	}
	v := g.value(l.Type, l.Cond, l.Flags, false)
	p := 40 + g.R.N(31)
	if l.Flags&FFake != 0 || g.R.N(100) < 10 {
		p = 30
		l.Flags |= FBargain
	}
	l.Start = Pct(v, p)
	if l.Start < 1 {
		l.Start = 1
	}
	l.End = g.Day + 2 + g.R.N(5)
	l.Bot = g.R.N(3)
	g.List[i] = l
}

// ---- hub actions ----

// Bid sets the player's maximum on a listing. It fails without cash, room or consent.
func (g *Game) Bid(i, max int) bool {
	l := &g.List[i]
	if !l.Active || l.End <= g.Day || max < l.Start || !g.CanPay(max) || !g.Fits(l.Type) {
		return false
	}
	if l.MyBid == 0 {
		g.Push(Event{l.End, EvAucEnd, i, 0})
	}
	l.MyBid = max
	return true
}

// Sell puts a shelf item on BidBox for a week with a reserve price.
func (g *Game) Sell(i, reserve int) bool {
	it := &g.Items[i]
	if it.Loc != LocShelf {
		return false
	}
	it.Loc = LocListed
	it.Flags &^= FStand
	it.Reserve = reserve
	g.Push(Event{g.Day + 7, EvSaleEnd, i, 0})
	return true
}

// JobOK tells whether a bench job can start on an item.
func (g *Game) JobOK(i, job int) bool {
	it := g.Items[i]
	return !g.BenchBusy && it.Loc == LocShelf && JobCats[job]&(1<<g.Edition.Items[it.Type].Cat) != 0 && g.Cash >= g.jobCost(job, 0)
}

func (g *Game) jobCost(job, solder int) int {
	if job == JobRecap && solder > 0 {
		return 8
	}
	return JobCost[job]
}

// StartJob puts an item on the bench. solder is 0 for the automatic recap, or 1+hits of the
// solder minigame (0-3 hits).
func (g *Game) StartJob(i, job, solder int) bool {
	if !g.JobOK(i, job) {
		return false
	}
	g.spend(g.jobCost(job, solder))
	g.Items[i].Loc = LocBench
	g.Items[i].Flags &^= FStand
	g.BenchBusy = true
	g.Push(Event{g.Day + JobDays[job], EvBench, i, job | solder<<4})
	return true
}

// ToggleStand marks a shelf item for the stand at the next market (up to four).
func (g *Game) ToggleStand(i int) bool {
	it := &g.Items[i]
	if it.Loc != LocShelf {
		return false
	}
	if it.Flags&FStand != 0 {
		it.Flags &^= FStand
		return true
	}
	n := 0
	for _, x := range g.Items {
		if x.Loc == LocShelf && x.Flags&FStand != 0 {
			n++
		}
	}
	if n >= MaxStand {
		return false
	}
	it.Flags |= FStand
	return true
}

// BookStand pays for a stand at the next flea market.
func (g *Game) BookStand() bool {
	if g.Stand || g.Cash < StandFee {
		return false
	}
	g.spend(StandFee)
	g.Stand = true
	return true
}

// NextExpo is the index of the next exhibition still to come, or -1.
func (g *Game) NextExpo() int {
	for e := 0; e < 3; e++ {
		if g.Edition.ExpoDays[e] > g.Day {
			return e
		}
	}
	return -1
}

// BookExpo pays the booth and puts up to six shelf items on the table.
func (g *Game) BookExpo(e int, items []int) bool {
	if e < 0 || g.ExpoBooked[e] || g.Edition.ExpoDays[e] <= g.Day || g.Cash < ExpoFee || len(items) == 0 || len(items) > MaxExpo {
		return false
	}
	for _, i := range items {
		if g.Items[i].Loc != LocShelf {
			return false
		}
	}
	g.spend(ExpoFee)
	g.ExpoBooked[e] = true
	for _, i := range items {
		g.Items[i].Loc = LocExpo
		g.Items[i].Flags &^= FStand
	}
	return true
}

// CallAbout asks the contacts who wants an item; the answer comes in a few days. It returns the
// collector, or -1 when nobody deals in it.
func (g *Game) CallAbout(i int) int {
	it := g.Items[i]
	if it.Loc != LocShelf {
		return -1
	}
	c := g.collectorFor(g.Edition.Items[it.Type].Cat)
	if c < 0 {
		return -1
	}
	g.Push(Event{g.Day + 2 + g.R.N(3), EvTrade, c, i + 1})
	return c
}

func (g *Game) collectorFor(cat int) int {
	for c, x := range Collectors {
		if c != CollectorJanos && x.Likes&(1<<cat) != 0 && x.MinRep <= g.Rep {
			return c
		}
	}
	if g.Rep >= Collectors[CollectorJanos].MinRep {
		return CollectorJanos
	}
	return -1
}

// ExtendGarage adds room once; Alex has to agree.
func (g *Game) ExtendGarage() bool {
	if g.Cap != SpaceStart || !g.CanPay(GarageCost) {
		return false
	}
	g.spend(GarageCost)
	g.Cap = SpaceExtended
	g.Cov[CovGarage]++
	return true
}

// ---- family threads ----

func (g *Game) familyResult(member int, there bool) {
	g.Hist = (g.Hist << 1) & 7
	if there {
		g.Hist |= 1
		g.Attended++
	} else {
		g.Missed++
	}
	if member&MemberAlex != 0 {
		if there {
			g.Alex = 0
		} else {
			g.Alex = 1
		}
	}
	if member&MemberLili != 0 {
		if there {
			switch g.Lili {
			case 0:
				g.Lili = 1
			case 1:
				g.Lili = 2
			case 3:
				g.Lili = 0
			}
		} else {
			switch g.Lili {
			case 0, 1:
				g.Lili = 3
			case 2:
				g.Lili = 1
			}
		}
	}
}
