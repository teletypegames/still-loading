package main

import (
	"fmt"
	"sort"

	"stillloading/sl/sim"
)

func report(edition *sim.Edition, n int) {
	fmt.Printf("%d\n", edition.Year)
	fmt.Printf("%-7s %-14s %7s %7s %7s %6s %6s %6s %6s %6s\n", "length", "strategy", "score", "p10", "p90", "bank%", "grail", "all%", "decis", "clash")
	for l := 0; l < 3; l++ {
		for s := 0; s < sim.NumStrategies; s++ {
			var scores []int
			var bank, grails, all, dec, clash int
			for k := 0; k < n; k++ {
				g := sim.New(edition, uint16(k*7919+1), l)
				sim.Play(g, s, nil)
				scores = append(scores, g.Score())
				if g.Bankrupt {
					bank++
				}
				o := g.GrailsOwned()
				grails += o
				if o == len(g.Grails) {
					all++
				}
				dec += g.Decisions
				clash += g.Clashes
			}
			sort.Ints(scores)
			sum := 0
			for _, x := range scores {
				sum += x
			}
			fmt.Printf("%-7s %-14s %7d %7d %7d %6.1f %6.2f %6.1f %6.1f %6.1f\n", sim.Lengths[l].Name, sim.StrategyNames[s],
				sum/n, scores[n/10], scores[n*9/10], 100*float64(bank)/float64(n), float64(grails)/float64(n),
				100*float64(all)/float64(n), float64(dec)/float64(n), float64(clash)/float64(n))
		}
	}
}
