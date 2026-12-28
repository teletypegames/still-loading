# still-loading-core

The common code of Still Loading, a retro-business sim: the rules, the texts, the screens and the songs in 6502
assembly (ACME), and the Go rule book they are checked against. Two games are built on it:

- [still-loading](https://git.teletypegames.org/games/still-loading) for the Commodore 64
- [still-loading-plus4](https://git.teletypegames.org/games/still-loading-plus4) for the Commodore Plus/4

It is not a program of its own: each game holds a released version of it as a git subtree in `lib/still-loading-core/`
and adds the machine: start-up, raster interrupt, input, sound, disk, pictures.

## A change of the game

1. Change it here, `make check`, commit; a new version in `VERSION`, and its tag `vX.Y.Z` once CI is green.
2. In both games pull the tag, build, `make selftest`, release:

```sh
git subtree pull --prefix=lib/still-loading-core https://git.teletypegames.org/games/still-loading-core vX.Y.Z --squash
```

(With `ttg-lib`: `TTG_LIB_HOST=https://git.teletypegames.org/games ttg-lib update still-loading-core vX.Y.Z`.)
Never edit `lib/still-loading-core/` in a game: what one machine needs differently becomes a name or a macro of the
contract below.

## What is in it

| Path | What |
|---|---|
| `core/defs.asm` | constants, zero page `$02`-`$90`, the year's state (from `STATE`), the helper macros, the effects' numbers |
| `core/math.asm`, `core/sim.asm`, `sim2.asm`, `sim3.asm` | the rules, the bot and the self-test |
| `core/text.asm` | printing: `+say`, `+sayc`, `+prc`, `+prtab` take their arguments after the `jsr` |
| `core/texts.asm` | the intro's variables |
| `core/ui.asm`, `hub.asm`, `help.asm`, `screens.asm`, `shop.asm`, `title.asm`, `story.asm` | menus and screens |
| `core/pic_stream.asm`, `pic_colours.asm`, `pic_vars.asm`, `pic_table.asm` | the machine-independent parts of the picture code |
| `core/songs.asm` | the two songs, in acmelib's tracker format |
| `core/selftest.asm` | the self-test build's screen (`-DAUTOPLAY=1`) |
| `core/gen/` | tables, the packed texts and the self-test's expected states, written by `make gen`, never by hand |
| `tools/sl` | the Go rule book: `go run . gen`, `report`, `play` (`-len 0\|1\|2`, `-seed N`; `help` lists the commands) |
| `test/` | the self-test on an emulated 6502 |

```sh
make check    # Go tests, core/gen/ matches tools/sl, four years on an emulated 6502 (needs Go and ACME)
make gen      # core/gen/ from the rules in tools/sl
make report   # the economy over many simulated years
```

The words are in `tools/sl/sim/texts.go` (screens) and `data.go` (items, people, news). `make gen` packs them together:
the most frequent pair of bytes becomes one token, again and again (`tools/sl/pack.go`); `print_z` unpacks while it prints.

The rules live twice, in Go and in 6502 assembly. The self-test proves that they agree bit for bit: the careful bot
plays four years, and after every step the state's hash has to equal Go's.

## Contract

ACME has no linker: a game pulls each file in with `!src "lib/still-loading-core/core/<file>.asm"` where it wants it,
and assembles from its own root. Its Makefile has `include lib/still-loading-core/still-loading-core.mk` and
`$(STILL_LOADING_CORE_SRCS)` among the program's dependencies.
[acmelib](https://git.teletypegames.org/libs/acmelib) lies beside it in `lib/acmelib/`: the chip and colour names,
`print_text`, `row_ptr`, `clear_screen`, `mul40lo` / `mul40hi`, `start_edge`, the tracker, the effects, the splash.

**Before `core/defs.asm`:** `SCREEN`, `COLRAM`, `COLOFF`, `BITMAP`, `STATE` (the year's state: `$780` bytes),
`DIM` (a faint text colour), `JOY_UP` … `JOY_FIRE`, and the machine's own zero page
(`$31`, `$34`, `$35`, `$3e`, `$6d`, and `$91` up).

**Names:**

| Name | What |
|---|---|
| `BORDER` | the border colour's register |
| `SEED_TIMER`, `SEED_RASTER` | two registers that never stand still: a new year's seed |
| `PHONE_PIC_ROW`, `PHONE_MENU_ROW` | the phone screen's picture and its menu |
| `KEY_BACK`, `KEY_RETURN` | the PETSCII of "back" and return |
| `INS_BASS`, `INS_LEAD`, `INS_BELL` | the songs' instruments |

**Macros** (defined after `defs.asm`, before the first code):

| Macro | What |
|---|---|
| `hub_draw` | draws the garage's picture and keeps a copy of its colours |
| `hub_shown` | the status bar is drawn too, A = 0: show the picture |
| `hub_light_tables`, `hub_light_row`, `hub_light_get`, `hub_lighter` | the flashing point: tables; `ptr1` / `ptr3` to a row's colours on the screen / as drawn; A = the byte at `(ptr3),y` (Y kept); a lighter colour byte |
| `text_mode_done` | the end of `text_mode`: wait until the whole screen shows text |

**Routines:** `read_key` (sets `key`, and `joynew` for return and the cursor keys), `rec_load` / `rec_save` (the records
`rec_score_lo` … on the disk), `pic_draw`, `pic_at`, `band_set`, `rl_get` (the pictures), `sfx_play` with a table entry
for each `SFX_*`, and in `gfx/` the pictures `core/pic_table.asm` lists, `hub`, `glyph_t` and `glyph_g`.

**Input:** the game sets `joyb` (held) and `joynew` (pressed this frame); `read_repeat` turns the stick's fire into a
choice when it is released, or into `KEY_BACK` when it is held for `HOLD_FRAMES`. The return key chooses at once.

A name that is missing is an ACME error.

## License

MIT, see [LICENSE](LICENSE).
