// Command sl is the Go reference of Still Loading: it simulates years for tuning (report),
// writes the 6502 tables and the self-test's expected hashes (gen), and plays a year in a
// terminal (play).
package main

import (
	"flag"
	"fmt"
	"os"

	"stillloading/sl/sim"
)

func main() {
	if len(os.Args) < 2 {
		fmt.Fprintln(os.Stderr, "usage: sl report|gen|play [flags]")
		os.Exit(2)
	}
	var err error
	switch os.Args[1] {
	case "report":
		fs := flag.NewFlagSet("report", flag.ExitOnError)
		n := fs.Int("n", 1000, "years per length and strategy")
		_ = fs.Parse(os.Args[2:])
		for _, edition := range sim.Editions {
			report(edition, *n)
		}
	case "gen":
		fs := flag.NewFlagSet("gen", flag.ExitOnError)
		root := fs.String("root", "../../core", "the folder gen/ is written into")
		_ = fs.Parse(os.Args[2:])
		err = generate(*root)
	case "play":
		fs := flag.NewFlagSet("play", flag.ExitOnError)
		seed := fs.Int("seed", 1977, "the year's seed")
		year := fs.Int("year", 2027, "1987, 1994, 2027 or 2038")
		length := fs.Int("len", 1, "0 short, 1 normal, 2 long")
		_ = fs.Parse(os.Args[2:])
		err = play(*year, uint16(*seed), *length)
	default:
		err = fmt.Errorf("unknown command %q", os.Args[1])
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, "sl:", err)
		os.Exit(1)
	}
}
