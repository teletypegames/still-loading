# Still Loading

A retro-business sim for the Commodore 64: buy, restore, trade and show old computers to fund the hobby,
chase a dream collection through 2027 - and don't miss your kid's school play.

A Commodore 64 game, built and published by WarpEngine: every push to the default branch builds it,
a version tag releases it.

## How to play

You collect old computers in 2027 and run a small retro business to pay for it. There are no
turns and no clock: the calendar jumps from one event to the next (a flea market, an auction
closing, a birthday). In the garage you choose what to look at with the joystick (port 2) or
the cursor keys, and FIRE / RETURN opens it; `N` jumps to the next event, `<-` goes back.

- **PC (BidBox)**: bid on auctions, or list your items for a week with a reserve.
- **Car**: the next flea markets; book a stand, and haggle at the stalls.
- **Workbench**: clean & test, recap, retrobrite, swap chips - or solder it yourself.
- **Phone**: collectors call with trades; call around about an item.
- **Poster**: book a booth at the retro expo and put six items on the table.
- **Calendar, shelf**: what comes, what you have, the year's five grails.

Not sure what to do? The line under the garage gives a tip, and the spots with something to
do flash. Grandpa Karl calls with a word of advice the first time it fits. A stall's ask and
a BidBox listing are marked a good buy, fair or too dear against your estimate. Each year has
five small goals (a sale on BidBox, a bench job, a flea market stand, an expo, a deal with a
collector): the first time, each one is worth a point of reputation.

When two things fall on the same day, you choose. The family remembers. The score at New
Year's Eve is your cash, the collection's value and the grails; the records are kept on the
disk (`SL.REC`).

The garage and the events are drawn in multicolor bitmap bands (the flea market, BidBox, the
workbench, the phone, the expo, the family, the office, the retro news) above a text screen;
the title and New Year's Eve have their own SID tunes.

The Go reference plays in the terminal too: `cd tools/sl && go run . play` (`help` lists the garage's
commands, `-len 0|1|2` for short, normal, long, `-seed N`).

## Build

```sh
make build      # the .prg and the .d64 (ACME, cc1541/c1541)
make run        # in VICE (x64sc)
make check      # the Go rule book's tests; gen/ must match tools/sl
make selftest   # the careful bot plays four years on the 6502: PASS when every state equals Go's
```

The rules live twice: in Go (`tools/sl`, the reference, with `cd tools/sl && go run . report`) and in
6502 assembly (`sim*.asm`). `gen/` is generated from the Go tables (`make gen`), and the self-test
proves the two agree bit for bit.

`gfx/` is generated from `assets_src/` by WarpEngine Paint (`warpengine-paint export`); the
TTG splash and the shared routines come from acmelib (`lib/acmelib`, a git subtree).

## License

MIT, see [LICENSE](LICENSE).
