package sim

// Pending kinds: what the screen shows after NEXT, and what it waits for.
const (
	PkNone = iota
	PkMonth
	PkForced
	PkNews
	PkRumour
	PkClash
	PkMarket
	PkExpo
	PkAucWon
	PkAucLast
	PkAucLost
	PkSale
	PkBench
	PkTrade
	PkFamily
	PkFamilyReq
	PkOvertime
	PkDeadline
	PkEnd
)

// Trade offer kinds.
const (
	TradeSwap       = 0
	TradeSell       = 1 // the collector sells you something
	TradeGrailOffer = 2
)

// StallItem is one thing on a market stall.
type StallItem struct {
	Type, Cond, Flags int
	Ask, Min          int
	Rounds            int
	State             int // 0 for sale, 1 bought, 2 final price, 3 insulted
}

// Pending is the open screen after NEXT.
type Pending struct {
	Kind int
	Ev   Event
	Ev2  Event
	// clash
	Compromise bool
	// market
	Open      int // bit per stall
	Stalls    [NumStalls][3]StallItem
	StandSold int
	StandCash int
	StandBack int // complaints: refunds
	BoxResult int // -1 junk, or the item index of the last box
	// auction / sale / bench / trade / expo / month
	Item     int
	Price    int
	Rival    int
	Cap      int
	Old, New int
	Fake     bool
	Sold     bool
	Refund   bool
	// trade
	Collector int
	TradeKind int
	HisType   int
	HisCond   int
	CashDiff  int
	Countered bool
	// expo
	Tickets int
	// family / work
	Late bool
}

// isPresence: the player has to be somewhere that day.
func (g *Game) isPresence(e Event) bool {
	switch e.Type {
	case EvMarket:
		return true
	case EvExpo:
		return g.ExpoBooked[e.A]
	case EvFamily:
		return g.Edition.Family[e.A].Kind == FamPresence
	case EvWork:
		return g.Edition.Work[e.A].Kind == WorkDeadline
	}
	return false
}

func (g *Game) pop() Event {
	e := g.Events[0]
	g.Events = g.Events[1:]
	return e
}

// Advance jumps to the next event that needs the player and returns its screen.
func (g *Game) Advance() *Pending {
	for {
		if g.Over || len(g.Events) == 0 {
			g.Over = true
			return &Pending{Kind: PkEnd}
		}
		for g.NextMonday <= g.Events[0].Day { // a tick may push an earlier event
			g.Day = g.NextMonday
			g.weekTick(g.NextMonday)
			g.NextMonday += 7
		}
		e := g.pop()
		g.Day = e.Day
		if g.isPresence(e) && len(g.Events) > 0 && g.Events[0].Day == e.Day && g.isPresence(g.Events[0]) {
			e2 := g.pop()
			g.Clashes++
			g.Decisions++
			p := &Pending{Kind: PkClash, Ev: e, Ev2: e2}
			p.Compromise = (e.Type == EvMarket && e2.Type == EvFamily) || (e.Type == EvFamily && e2.Type == EvMarket)
			return p
		}
		if p := g.dispatch(e); p != nil {
			return p
		}
	}
}

// dispatch runs one event; nil means nothing to show.
func (g *Game) dispatch(e Event) *Pending {
	switch e.Type {
	case EvMonth:
		g.earn(Allowance)
		p := &Pending{Kind: PkMonth, Ev: e, Price: g.MonthIn, Rival: g.MonthOut}
		g.MonthIn, g.MonthOut = 0, 0
		return p
	case EvMarket:
		return g.openMarket(e, false)
	case EvExpo:
		if !g.ExpoBooked[e.A] {
			return nil
		}
		return g.expo(e)
	case EvAucEnd:
		return g.auctionEnd(e)
	case EvSaleEnd:
		return g.saleEnd(e)
	case EvBench:
		return g.benchDone(e)
	case EvTrade:
		return g.trade(e)
	case EvNews:
		return g.news(e)
	case EvFamily:
		f := g.Edition.Family[e.A]
		if f.Kind == FamRequest {
			g.Decisions++
			return &Pending{Kind: PkFamilyReq, Ev: e}
		}
		g.spend(f.Cost)
		g.familyResult(f.Member, true)
		return &Pending{Kind: PkFamily, Ev: e}
	case EvWork:
		if g.Edition.Work[e.A].Kind == WorkOvertime {
			g.Decisions++
			return &Pending{Kind: PkOvertime, Ev: e}
		}
		return &Pending{Kind: PkDeadline, Ev: e}
	case EvGrailAuc:
		return g.grailAuction(e)
	case EvEnd:
		g.Over = true
		return &Pending{Kind: PkEnd}
	}
	return nil
}

// missed runs the consequence of the event the player did not choose.
func (g *Game) missed(e Event) {
	switch e.Type {
	case EvMarket:
		g.Stand = false
	case EvExpo:
		g.Cov[CovMissedExpo]++
		for i := range g.Items {
			if g.Items[i].Loc == LocExpo {
				g.Items[i].Loc = LocShelf
			}
		}
	case EvFamily:
		g.familyResult(g.Edition.Family[e.A].Member, false)
	case EvWork:
		g.spend(DeadlinePenalty)
		g.Cov[CovDeadline]++
	}
}

// Choose settles a clash: 0 the first event, 1 the second, 2 the compromise (market at dawn,
// family later: maybe late).
func (g *Game) Choose(p *Pending, c int) *Pending {
	if c == 2 && p.Compromise {
		mk, fam := p.Ev, p.Ev2
		if mk.Type != EvMarket {
			mk, fam = fam, mk
		}
		late := g.R.N(2) == 0
		f := g.Edition.Family[fam.A]
		if late {
			g.familyResult(f.Member, false)
			g.Cov[CovDawnLate]++
		} else {
			g.Cov[CovDawnThere]++
			g.spend(f.Cost)
			g.familyResult(f.Member, true)
		}
		q := g.openMarket(mk, true)
		q.Late = late
		return q
	}
	take, skip := p.Ev, p.Ev2
	if c == 1 {
		take, skip = skip, take
	}
	g.missed(skip)
	if q := g.dispatch(take); q != nil {
		return q
	}
	return g.Advance()
}

// ---- month end ----

// MustSell tells whether the cash is below zero after a month end.
func (g *Game) MustSell() bool {
	return g.Cash < 0
}

// ForceSell sells an owned item at 60% of its value to cover a debt.
func (g *Game) ForceSell(i int) bool {
	it := g.Items[i]
	if it.Loc == LocNone {
		return false
	}
	if it.Loc == LocBench {
		g.BenchBusy = false
	}
	g.Cov[CovForceSell]++
	g.earn(Pct(g.Value(it), 60))
	g.Items[i].Loc = LocNone
	return true
}

// CheckBankrupt ends the year when the cash is below zero and nothing is left to sell.
func (g *Game) CheckBankrupt() bool {
	if g.Cash >= 0 {
		return false
	}
	for _, it := range g.Items {
		if it.Loc != LocNone {
			return false
		}
	}
	g.Bankrupt = true
	g.Over = true
	return true
}

// ---- news ----

func (g *Game) news(e Event) *Pending {
	n := g.Edition.News[e.A]
	switch n.Effect {
	case NewsTrend:
		t := g.Trend[n.A] + n.B
		if t < 50 {
			t = 50
			g.Cov[CovTrendLow]++
		}
		if t > 200 {
			t = 200
			g.Cov[CovTrendHigh]++
		}
		g.Trend[n.A] = t
	case NewsFakes:
		g.FakeWeeks = n.B
		g.Cov[CovNewsFakes]++
	case NewsMarket:
		g.Push(Event{g.Day + 3, EvMarket, 0, 0})
		g.Cov[CovNewsMarket]++
	case NewsCash:
		g.Cov[CovNewsCash]++
		if n.B < 0 {
			g.spend(-n.B * 5)
		} else {
			g.earn(n.B * 5)
		}
	}
	return &Pending{Kind: PkNews, Ev: e}
}

// ---- the flea market ----

func (g *Game) stallItem(k int) StallItem {
	var s StallItem
	s.Type = g.randomType(StallCats[k])
	s.Cond = g.R.N(5)
	unk := 25
	if k == StallGrandpa {
		unk = 50
	}
	if g.R.N(100) < unk {
		s.Flags |= FUnknown
	}
	if g.R.N(100) < 10 {
		s.Flags |= FBoxed
	}
	if k != StallDealer && g.R.N(100) < g.fakeChance()/2 {
		s.Flags |= FFake
	}
	v := g.value(s.Type, s.Cond, s.Flags, false)
	s.Ask = Pct(v, StallAsk[k])
	if s.Ask < 2 {
		s.Ask = 2
	}
	s.Min = Pct(s.Ask, StallMin[k])
	return s
}

func (g *Game) openMarket(e Event, dawn bool) *Pending {
	g.Decisions++
	p := &Pending{Kind: PkMarket, Ev: e, BoxResult: -2}
	if dawn {
		p.Open = 1<<StallGrandpa | 1<<StallCable
	} else {
		p.Open = 0xf
	}
	if g.Stand {
		g.Stand = false
		g.goal(GoalStand)
		for i := range g.Items {
			it := &g.Items[i]
			if it.Loc != LocShelf || it.Flags&FStand == 0 {
				continue
			}
			ch := 55
			if g.Mirabelle == 1 || g.Mirabelle == 2 {
				ch += 20
			}
			if dawn {
				ch >>= 1
			}
			if g.R.N(100) < ch {
				v := g.value(it.Type, it.Cond, it.Flags, false)
				price := Pct(v, 90+g.R.N(30))
				g.earn(price)
				p.StandSold++
				g.Cov[CovStandSold]++
				p.StandCash += price
				it.Loc = LocNone
				if it.Flags&FFake != 0 && g.R.N(100) < 40 {
					g.spend(price)
					p.StandBack++
					g.Cov[CovStandBack]++
					g.repDown()
				}
			}
		}
	}
	for i := range g.Items {
		g.Items[i].Flags &^= FStand
	}
	for k := 0; k < NumStalls; k++ {
		if k == StallBoxLady {
			continue
		}
		for j := 0; j < 3; j++ {
			p.Stalls[k][j] = g.stallItem(k)
		}
	}
	if e.B > 0 {
		t := g.Grails[e.B-1]
		g.Cov[CovRumour]++
		v := g.value(t, 3, 0, false)
		p.Stalls[StallDealer][0] = StallItem{Type: t, Cond: 3, Ask: v, Min: Pct(v, 90)}
	}
	return p
}

func (g *Game) repDown() {
	if g.Rep > 0 {
		g.Rep--
	}
}

func (g *Game) repUp() {
	if g.Rep < 5 {
		g.Rep++
	}
}

// goal marks a small goal reached; the first time it raises the reputation.
func (g *Game) goal(b int) {
	if g.Goals&b != 0 {
		return
	}
	g.Goals |= b
	g.repUp()
}

// Haggle offers pct (60, 70, 80 or 90) of the current ask. It returns 1 when bought, 0 when the
// seller comes down, -1 when the seller is done haggling.
func (g *Game) Haggle(p *Pending, k, j, pct int) int {
	s := &p.Stalls[k][j]
	if p.Open&(1<<k) == 0 || s.State != 0 {
		return -1
	}
	offer := Pct(s.Ask, pct)
	if offer >= s.Min {
		if !g.CanPay(offer) || !g.Fits(s.Type) {
			return -1
		}
		g.buyStall(s, offer)
		g.Cov[CovHaggleBuy]++
		return 1
	}
	s.Rounds++
	if offer < Pct(s.Min, 75) {
		s.State = 3
		g.Cov[CovInsult]++
		return -1
	}
	s.Ask = (s.Ask + s.Min) >> 1
	if s.Rounds >= 3 {
		s.State = 2
		g.Cov[CovFinal]++
		return -1
	}
	return 0
}

// BuyAsk pays the current ask.
func (g *Game) BuyAsk(p *Pending, k, j int) bool {
	s := &p.Stalls[k][j]
	if p.Open&(1<<k) == 0 || s.State == 1 || !g.CanPay(s.Ask) || !g.Fits(s.Type) {
		return false
	}
	g.buyStall(s, s.Ask)
	return true
}

func (g *Game) buyStall(s *StallItem, price int) {
	g.spend(price)
	g.add(s.Type, s.Cond, s.Flags, price)
	s.State = 1
}

// Box buys a mystery box from the box lady: mostly cables, sometimes a find.
func (g *Game) Box(p *Pending) bool {
	if p.Open&(1<<StallBoxLady) == 0 || g.Cash < BoxPrice || g.freeSlot() < 0 {
		return false
	}
	g.spend(BoxPrice)
	r := g.R.N(100)
	p.BoxResult = -1
	var mask int
	switch {
	case r < 55:
		g.Cov[CovBoxJunk]++
		return true
	case r < 85:
		mask = 1<<CatChip | 1<<CatController | 1<<CatSoftware
	default:
		mask = 1<<CatCart | 1<<CatDrive
	}
	t := g.randomType(mask)
	c := g.R.N(5)
	if !g.Fits(t) {
		return true
	}
	p.BoxResult = g.add(t, c, FUnknown, BoxPrice)
	g.Cov[CovBoxFind]++
	return true
}

// ---- the exhibition ----

func (g *Game) expo(e Event) *Pending {
	n := 40
	var m, d, mon bool
	for i := range g.Items {
		it := &g.Items[i]
		if it.Loc != LocExpo {
			continue
		}
		a := g.Estimate(it.Type, it.Cond, it.Flags) / 50
		if a > 20 {
			a = 20
		}
		n += a
		c := g.Edition.Items[it.Type].Cat
		switch c {
		case CatMachine:
			m = true
		case CatDrive:
			d = true
		case CatMonitor:
			mon = true
		}
		if c == g.Edition.ExpoThemes[e.A] {
			n += 10
		}
		it.Loc = LocShelf
	}
	if m && d && mon {
		n += 30
	}
	if g.Mirabelle == 2 {
		n += n >> 2
	}
	g.earn(n)
	g.repUp()
	g.goal(GoalExpo)
	for gi, t := range g.Grails {
		if g.Contacted&(1<<gi) != 0 || g.owns(t) {
			continue
		}
		g.Contacted |= 1 << gi
		g.Push(Event{g.Day + 3 + g.R.N(5), EvTrade, CollectorJanos, TradeGrail + gi})
		break
	}
	return &Pending{Kind: PkExpo, Ev: e, Tickets: n}
}

func (g *Game) owns(t int) bool {
	for _, it := range g.Items {
		if it.Loc != LocNone && it.Type == t {
			return true
		}
	}
	return false
}

// ---- BidBox ----

func (g *Game) auctionEnd(e Event) *Pending {
	l := &g.List[e.A]
	if !l.Active || l.MyBid == 0 {
		return nil
	}
	g.Decisions++
	v := g.value(l.Type, l.Cond, l.Flags, false)
	c := Pct(v, 75+g.R.N(51))
	if l.Bot == 1 {
		c += c >> 2
	}
	if c < l.Start {
		c = l.Start
	}
	if l.MyBid >= c {
		price := c + 5
		if price > l.MyBid {
			price = l.MyBid
		}
		return g.win(e, price)
	}
	extra := 41
	if l.Bot == 1 {
		extra = 61
	}
	r := c + g.R.N(extra)
	return &Pending{Kind: PkAucLast, Ev: e, Price: c, Rival: r}
}

// RaiseSteps are the two raises offered in the last minute.
var RaiseSteps = [2]int{10, 30}

// Raise answers the last minute: 0 or 1 raises by RaiseSteps, -1 lets it go.
func (g *Game) Raise(p *Pending, opt int) *Pending {
	if opt < 0 {
		g.List[p.Ev.A].Active = false
		return &Pending{Kind: PkAucLost, Ev: p.Ev}
	}
	x := p.Price + RaiseSteps[opt]
	if x >= p.Rival {
		g.Cov[CovRaiseWin]++
		return g.win(p.Ev, x)
	}
	g.Cov[CovRaiseLose]++
	g.List[p.Ev.A].Active = false
	return &Pending{Kind: PkAucLost, Ev: p.Ev, Price: p.Rival}
}

func (g *Game) win(e Event, price int) *Pending {
	l := &g.List[e.A]
	l.Active = false
	total := price + price/20
	if total > g.Cash || !g.Fits(l.Type) {
		g.repDown()
		g.Cov[CovWinFail]++
		return &Pending{Kind: PkAucLost, Ev: e, Price: -1}
	}
	g.spend(total)
	i := g.add(l.Type, l.Cond, l.Flags, price)
	return &Pending{Kind: PkAucWon, Ev: e, Item: i, Price: price}
}

func (g *Game) grailAuction(e Event) *Pending {
	slot := -1
	for i := NumListings - 1; i >= 0; i-- {
		if !g.List[i].Active || g.List[i].MyBid == 0 {
			slot = i
			break
		}
	}
	if slot < 0 {
		return nil
	}
	t := g.Grails[e.A]
	v := g.value(t, 3, 0, false)
	g.List[slot] = Listing{Active: true, Type: t, Cond: 3, Start: Pct(v, 60), End: g.Day + 5, Bot: 1}
	return &Pending{Kind: PkRumour, Ev: e, Item: slot}
}

func (g *Game) saleEnd(e Event) *Pending {
	it := &g.Items[e.A]
	if it.Loc != LocListed {
		return nil
	}
	v := g.value(it.Type, it.Cond, it.Flags, false)
	d := Pct(v, 70+g.R.N(61)+4*g.Rep)
	p := &Pending{Kind: PkSale, Ev: e, Item: e.A, Price: d}
	if d < it.Reserve {
		it.Loc = LocShelf
		g.Cov[CovSaleUnsold]++
		return p
	}
	p.Sold = true
	net := d - d/20
	g.earn(net)
	if it.Flags&FFake != 0 && g.R.N(100) < 50 {
		g.spend(net)
		p.Refund = true
		g.Cov[CovSaleRefund]++
		g.repDown()
	}
	g.goal(GoalSale)
	it.Loc = LocNone
	return p
}

// ---- the bench ----

func (g *Game) benchDone(e Event) *Pending {
	it := &g.Items[e.A]
	g.BenchBusy = false
	p := &Pending{Kind: PkBench, Ev: e, Item: e.A, Old: it.Cond}
	job, solder := e.B&15, e.B>>4
	c := it.Cond
	switch job {
	case JobClean:
		if it.Flags&FFake != 0 {
			it.Flags |= FKnownFake
			p.Fake = true
			g.Cov[CovFakeFound]++
		}
		if c < 2 {
			c++
		}
	case JobRecap:
		if solder > 0 {
			c += [4]int{-1, 0, 1, 2}[solder-1]
		} else if g.R.N(100) < 10 {
			c--
			g.Cov[CovRecapDown]++
		} else {
			c++
			if g.R.N(100) < 40 {
				c++
			}
		}
	case JobRetro:
		m := Month(g.Day)
		if (m >= 5 && m <= 8) || g.R.N(100) < 30 {
			c++
		}
	case JobChip:
		c += 2
	}
	if c < 0 {
		c = 0
	}
	if c > 4 {
		c = 4
	}
	it.Cond = c
	it.Flags &^= FUnknown
	it.Loc = LocShelf
	p.New = c
	g.goal(GoalFix)
	return p
}

// ---- trades ----

func (g *Game) trade(e Event) *Pending {
	p := &Pending{Kind: PkTrade, Ev: e, Collector: e.A, Item: -1}
	if e.B >= TradeGrail {
		gi := e.B - TradeGrail
		t := g.Grails[gi]
		if g.owns(t) {
			return nil
		}
		g.Decisions++
		p.TradeKind = TradeGrailOffer
		g.Cov[CovTradeGrail]++
		p.HisType = t
		p.HisCond = 3
		p.CashDiff = -g.value(t, 3, 0, false)
		return p
	}
	likes := Collectors[e.A].Likes
	if e.B > 0 {
		i := e.B - 1
		if g.Items[i].Loc != LocShelf {
			return nil
		}
		p.Item = i
	} else {
		for i, it := range g.Items {
			if it.Loc == LocShelf && !g.Edition.Items[it.Type].Grail && likes&(1<<g.Edition.Items[it.Type].Cat) != 0 {
				p.Item = i
				break
			}
		}
	}
	g.Decisions++
	p.HisType = g.randomType(likes)
	p.HisCond = 2 + g.R.N(3)
	hv := g.value(p.HisType, p.HisCond, 0, false)
	if p.Item < 0 {
		p.TradeKind = TradeSell
		g.Cov[CovTradeSell]++
		p.CashDiff = -Pct(hv, 110)
		return p
	}
	yours := g.Items[p.Item]
	yv := g.value(yours.Type, yours.Cond, yours.Flags, false)
	p.TradeKind = TradeSwap
	g.Cov[CovTradeSwap]++
	p.CashDiff = Pct(yv, 110) - hv
	return p
}

// TradeOK tells whether the player can accept the offer as it stands.
func (g *Game) TradeOK(p *Pending) bool {
	if p.CashDiff < 0 && !g.CanPay(-p.CashDiff) {
		return false
	}
	if p.TradeKind != TradeSwap {
		return g.Fits(p.HisType)
	}
	yours := g.Items[p.Item]
	return yours.Loc == LocShelf && g.SpaceUsed()-g.Edition.Items[yours.Type].Size+g.Edition.Items[p.HisType].Size <= g.Cap
}

// Accept takes the offer.
func (g *Game) Accept(p *Pending) bool {
	if !g.TradeOK(p) {
		return false
	}
	if p.TradeKind == TradeSwap {
		g.Items[p.Item].Loc = LocNone
	}
	if p.CashDiff < 0 {
		g.spend(-p.CashDiff)
	} else {
		g.earn(p.CashDiff)
	}
	g.add(p.HisType, p.HisCond, 0, 0)
	g.goal(GoalTrade)
	return true
}

// Counter asks for a better deal once: 20 more (or 10% off a grail). It returns false when the
// collector hangs up.
func (g *Game) Counter(p *Pending) bool {
	if p.Countered {
		return false
	}
	p.Countered = true
	if g.R.N(100) < 30+10*g.Rep {
		if p.TradeKind == TradeGrailOffer {
			p.CashDiff -= p.CashDiff / 10
		} else {
			p.CashDiff += 20
		}
		g.Cov[CovCounter]++
		return true
	}
	return false
}

// ---- family and work answers ----

// FamilyAnswer answers a request: yes costs its price and counts as being there.
func (g *Game) FamilyAnswer(p *Pending, yes bool) {
	f := g.Edition.Family[p.Ev.A]
	if yes {
		g.spend(f.Cost)
	}
	g.familyResult(f.Member, yes)
}

// OvertimeAnswer: yes pays, and the evening is gone; no counts as an evening at home.
func (g *Game) OvertimeAnswer(yes bool) {
	if yes {
		g.earn(OvertimePay)
	}
	g.familyResult(MemberSunshine, !yes)
}

// TrendCheck runs a trend news on a trend set to start and returns the new trend and the branch it ran (CovTrendHigh,
// CovTrendLow, or -1): the self-test's check of the clamp, which a played year does not reach (the trends drift
// back to 100 every week, and no news moves one by more than 60).
func TrendCheck(edition *Edition, start, news int) (int, int) {
	g := New(edition, 1, 1)
	n := g.Edition.News[news]
	g.Trend[n.A] = start
	g.news(Event{Type: EvNews, A: news})
	switch {
	case g.Cov[CovTrendHigh] > 0:
		return g.Trend[n.A], CovTrendHigh
	case g.Cov[CovTrendLow] > 0:
		return g.Trend[n.A], CovTrendLow
	}
	return g.Trend[n.A], -1
}
