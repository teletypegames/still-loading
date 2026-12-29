package sim

// Bot strategies for simulated years. Strategy 0 (Careful) is the self-test's player: the 6502
// build plays the very same moves, so it takes no random numbers of its own and decides only
// from the state.
const (
	Careful = iota
	Risky
	BusinessOnly
	FamilyFirst
	NumStrategies
)

var StrategyNames = [NumStrategies]string{"careful", "risky", "business-only", "family-first"}

// Hash folds the state into 16 bits: rotate left, xor the byte.
func (g *Game) Hash() uint16 {
	h := uint16(0x5354)
	add := func(b int) {
		h = (h<<1 | h>>15) ^ uint16(byte(b))
	}
	add(g.Day)
	add(g.Day >> 8)
	add(g.Cash)
	add(g.Cash >> 8)
	add(g.Cash >> 16)
	add(g.Rep)
	add(g.Sunshine)
	add(g.Mirabelle)
	add(g.Hist)
	add(g.Cap)
	add(g.Goals)
	for _, t := range g.Trend {
		add(t)
	}
	add(int(g.R.S))
	add(int(g.R.S >> 8))
	for _, it := range g.Items {
		add(it.Type)
		add(it.Cond)
		add(it.Flags)
		add(it.Loc)
		add(it.Paid)
		add(it.Paid >> 8)
	}
	return h
}

// Play runs a whole year with a strategy; after every NEXT and its answers it calls step (may be nil) with the
// state's hash.
func Play(g *Game, strat int, step func(*Game)) {
	for !g.Over {
		botHub(g, strat)
		p := g.Advance()
		for p != nil && p.Kind != PkEnd {
			p = botAnswer(g, p, strat)
		}
		if step != nil {
			step(g)
		}
	}
}

func shelfIndex(g *Game, f func(Inst) bool) int {
	for i, it := range g.Items {
		if it.Loc == LocShelf && f(it) {
			return i
		}
	}
	return -1
}

func botHub(g *Game, strat int) {
	if !g.BenchBusy {
		if i := shelfIndex(g, func(it Inst) bool { return it.Flags&FUnknown != 0 }); i >= 0 {
			g.StartJob(i, JobClean, 0)
		} else if i := shelfIndex(g, func(it Inst) bool {
			return it.Cond <= 2 && JobCats[JobRecap]&(1<<g.Edition.Items[it.Type].Cat) != 0
		}); i >= 0 && g.Cash >= 100 {
			g.StartJob(i, JobRecap, 0)
		}
	}
	slot := (g.Day / 7) % NumListings
	l := g.List[slot]
	div := 3
	if strat == Risky {
		div = 2
	}
	if l.Active && l.MyBid == 0 && l.End > g.Day {
		est := g.Estimate(l.Type, l.Cond, l.Flags)
		isGrail := g.Edition.Items[l.Type].Grail
		want := est
		if isGrail {
			want = Pct(est, 120)
		}
		if strat == Risky || l.Flags&FBargain == 0 || isGrail {
			if want <= g.Cash/div || (isGrail && want <= g.Cash) {
				g.Bid(slot, want)
			}
		}
	}
	if g.Cash < 200 {
		if i := shelfIndex(g, func(it Inst) bool { return !g.Edition.Items[it.Type].Grail && it.Flags&FKnownFake == 0 }); i >= 0 {
			g.Sell(i, g.Estimate(g.Items[i].Type, g.Items[i].Cond, g.Items[i].Flags))
		}
	}
	if strat == Risky || strat == BusinessOnly {
		if i := shelfIndex(g, func(it Inst) bool {
			return !g.Edition.Items[it.Type].Grail && it.Flags&(FUnknown|FKnownFake) == 0 && it.Cond >= 3 && it.Paid > 0 &&
				Pct(g.Estimate(it.Type, it.Cond, it.Flags), 70) > it.Paid
		}); i >= 0 {
			g.Sell(i, Pct(g.Estimate(g.Items[i].Type, g.Items[i].Cond, g.Items[i].Flags), 105))
		}
	}
	if i := shelfIndex(g, func(it Inst) bool { return it.Flags&FKnownFake != 0 }); i >= 0 {
		g.Sell(i, 1)
	}
	if e := g.NextExpo(); e >= 0 && !g.ExpoBooked[e] && g.Cash >= 150 {
		var items []int
		for i, it := range g.Items {
			if it.Loc == LocShelf && len(items) < MaxExpo {
				items = append(items, i)
			}
		}
		if len(items) > 0 {
			g.BookExpo(e, items)
		}
	}
	standCash := 50
	if strat == Careful {
		standCash = 100
	}
	if !g.Stand && g.Cash >= standCash {
		n := 0
		for i, it := range g.Items {
			if n < 2 && it.Loc == LocShelf && !g.Edition.Items[it.Type].Grail && it.Flags&FUnknown == 0 && it.Cond >= 2 {
				if g.ToggleStand(i) {
					n++
				}
			}
		}
		if n > 0 {
			g.BookStand()
		}
	}
	if g.Cap == SpaceStart && g.SpaceUsed() > g.Cap-4 && g.Cash >= 600 {
		g.ExtendGarage()
	}
}

func botAnswer(g *Game, p *Pending, strat int) *Pending {
	switch p.Kind {
	case PkMonth:
		if strat == Careful {
			if i := shelfIndex(g, func(it Inst) bool {
				return !g.Edition.Items[it.Type].Grail && it.Flags&(FUnknown|FKnownFake) == 0 && it.Cond >= 3
			}); i >= 0 {
				g.CallAbout(i)
			}
		}
		for g.MustSell() {
			sold := false
			for i, it := range g.Items {
				if it.Loc != LocNone {
					g.ForceSell(i)
					sold = true
					break
				}
			}
			if !sold {
				g.CheckBankrupt()
				break
			}
		}
	case PkClash:
		c := g.Day & 1
		switch strat {
		case BusinessOnly:
			c = 0
			if p.Ev.Type == EvFamily {
				c = 1
			}
		case FamilyFirst:
			c = 0
			if p.Ev2.Type == EvFamily {
				c = 1
			}
		}
		if p.Compromise && (strat == Risky || (strat == Careful && g.Day%3 == 2)) {
			c = 2
		}
		return g.Choose(p, c)
	case PkMarket:
		botMarket(g, p, strat)
	case PkAucLast:
		if g.CanPay(p.Price+RaiseSteps[0]+(p.Price+RaiseSteps[0])/20) && g.Fits(g.List[p.Ev.A].Type) {
			return g.Raise(p, 0)
		}
		return g.Raise(p, -1)
	case PkTrade:
		if p.CashDiff >= 0 && g.TradeOK(p) {
			g.Accept(p)
		} else if p.TradeKind == TradeGrailOffer && g.TradeOK(p) {
			g.Accept(p)
		} else if p.TradeKind == TradeGrailOffer && g.Counter(p) && g.TradeOK(p) {
			g.Accept(p)
		}
	case PkFamilyReq:
		g.FamilyAnswer(p, strat != BusinessOnly)
	case PkOvertime:
		g.OvertimeAnswer(strat == BusinessOnly || (strat != FamilyFirst && g.Cash < 300))
	}
	return nil
}

func botMarket(g *Game, p *Pending, strat int) {
	for k := 0; k < NumStalls; k++ {
		if p.Open&(1<<k) == 0 || k == StallBoxLady {
			continue
		}
		for j := 0; j < 3; j++ {
			s := &p.Stalls[k][j]
			if g.Edition.Items[s.Type].Grail {
				if g.CanPay(s.Ask) && g.Fits(s.Type) {
					g.BuyAsk(p, k, j)
				}
				continue
			}
			cheap := Pct(g.Estimate(s.Type, s.Cond, s.Flags), 75) > s.Ask
			pct := 80
			if strat == Careful && (k == StallDealer || g.Day&1 != 0) {
				pct = 60
			}
			if (k != StallGrandpa && !(strat != Careful && cheap) && !(strat == Careful && k == StallDealer)) || s.Ask > g.Cash/4 {
				continue
			}
			for s.State == 0 {
				if g.Haggle(p, k, j, pct) != 0 {
					break
				}
			}
		}
	}
	if (strat == Risky && g.Cash >= 100) || (strat == Careful && g.Cash >= 300) {
		g.Box(p)
	}
}
