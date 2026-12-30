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
| `core/rules.asm`, `screens.asm`, `wall.asm` | the files a game pulls in: the rules, the bot and the self-test; what the player sees; the photo and the slate, apart, so that a game can place them |
| `core/base/` | `defs.asm`: constants, zero page `$02`-`$90`, the year's state (from `STATE`), the helper macros, the effects' numbers; `text.asm`: printing (`+say`, `+sayc`, `+prc`, `+prtab` take their arguments after the `jsr`); arithmetic; `disk.asm`: the texts, the pictures, the records (`SL.REC`), the saved year (`SL.SAV`); the two songs, in acmelib's tracker format |
| `core/picture/` | the machine-independent parts of the picture code; `picture_off` takes the picture away before a new screen and before the disk works |
| `core/ui/` | the frame of a screen, menus, lists, the amount field, prices. `+window`: a screen of the garage in a window that rises over its picture, with the bar over the selected row; `+screen`: a place of its own, on the whole screen; `+centeropt`: a menu of one column in the middle of the screen, which scrolls |
| `core/title/` | outside a year: the intro, the main menu, the language, the year, the records, the showcase, the story |
| `core/garage/` | the garage: the picture and its points, the panel, the item in the hand, NEXT, the hints, grandpa Karl, the small goals, the slate (what was done, day by day), the cat and the car that drives out |
| `core/calendar/`, `bidbox/`, `bench/`, `shelf/`, `phone/`, `car/`, `market/`, `expo/`, `family/`, `work/`, `news/`, `year/` | a part of the game each: its rules in `rules.asm` (what draws nothing and has a twin in `tools/sl/sim`), and a file for each of its windows and screens |
| `core/test/` | the careful bot, the self-test and its screen (`-DAUTOPLAY=1`) |
| `core/gen/` | tables, the packed texts of each language and year (`english.asm`, `magyar87.asm` …), the grails' stories, and each year's numbers and self-test states, written by `make gen`, never by hand |
| `tools/sl` | the Go rule book: `go run . gen`, `report`, `play` (`-year 1987\|1994\|2027\|2038`, `-len 0\|1\|2`, `-seed N`; `help` lists the commands) |
| `test/` | the self-test on an emulated 6502 |

```sh
make check    # Go tests, core/gen/ matches tools/sl, self-test years of every edition on an emulated 6502 (needs Go and ACME)
make gen      # core/gen/ from the rules in tools/sl
make report   # the economy over many simulated years
```

The words are in `tools/sl/sim/texts.go` (screens), `data.go` (people, the bench) and `edition_<year>.go` (items, news); the Hungarian ones in
`hungarian.go`, found by the English label: a missing or a surplus translation stops `make gen`. It packs a language's
texts together: the most frequent pair of bytes becomes one token, again and again (`tools/sl/pack.go`); `print_z`
unpacks while it prints.

## The years

The player chooses the year: 1987, 1994, 2027 or 2038. An edition (`sim/edition.go`) has its own things, prices, news,
expo days, eight of the grails of `sim/grails.go`, and the words that differ from the base, in both languages. The
rules and the size of every table are the same, and `make report` shows that no year pays much better than another.
The numbers of an edition lie in its language file, after the head (`year_tables`): a file is a language and a year.
An edition's id is in the saved year and in the records; 0 is 2027. The self-test loads no file: it assembles
`core/gen/year_<year>.asm` at a label `year_tables` of its own.

A new year: its `edition_<year>.go`, its place in `Editions`, its row in `core/title/year_choice.asm`,
`core/title/records.asm`, `core/garage/picture.asm` (the calendar on the wall) and `core/base/disk.asm` (the file's digits), and in both games a folder for each
language. No leap years: the tables have 365 days.

## Languages

Each language is, for each year, a file of its own on the disk, loaded to `TEXTS` (`TEXTS_SIZE` bytes). Its head is the same in every
language: an id made from the layout, its end, the order of a date, and the place of each text's address. The program
only knows the places (`txt_*`, `tx_*_lo` / `tx_*_hi`), so a new language needs no change of the program's code but its
row in the menu of `core/title/language.asm`. A file of another version has another id and is refused. The few words needed
before a language is there (`OwnTexts` in `sim/language.go`) are in the program.

A new language: its map beside `hungarian.go`, its row in `sim/language.go`, `gen.go` and `core/title/language.asm`, and in
both games a folder with a `main.asm`. The texts are in the ROM's lower and upper case set. Letters outside it, small
and capital, take the screen codes from `FIRST_ACCENT` on (`tools/sl/pack.go`), and the pad and the iron of the bench
and the main menu's arrows (two characters each) follow them (`BALL_MARK`, `IRON_MARK`, `ARROW_UP`, `ARROW_DOWN`); the games draw all of these in `gfx/accents.asm`.

## The saved year

`SL.SAV` holds the year's state and the diary (`SAVE_PAGES` pages) with an id and a checksum. A year of the first
format (`SAVE_ID_FIRST`, a page less) is loaded too, with an empty diary. Saving writes a new file (`SL.NEW`)
first and then puts it in the old one's place, so a failed save leaves the old year. Loading reads into `LOADBUF` and
takes the year over only when it is whole. The format is the same on both machines. A change of the state's layout
needs a new `SAVE_ID`.

## The showcase

A grail owned in any year stays in the showcase (`core/title/showcase.asm`, from the main menu): a bit per grail at the end
of `SL.REC`, after the records. Each has a file on the disk, `GRAIL01` … `GRAIL16`, assembled to `LOADBUF`: its rows, its
colour (the Plus/4's `$ff16`), the address of its picture (WarpEngine Paint's packed one), its story in both languages
(`core/gen/grail01.asm` …). The game's `pic_loaded` draws the loaded picture from row Y on. Without its file a grail's
screen has only the name. A picture has room for eleven rows. The disk has to keep 15 free blocks, or a saved year cannot be
written over (the new file is there before the old one goes). The photos of the family album, `PHOTO1` … `PHOTO6`, are the same without a story, and
so is the picture of the expo's day, `PHOTO7` (`PHOTO_EXPO`): without its file the screen has only its words.

The rules live twice, in Go and in 6502 assembly. The self-test proves that they agree bit for bit: the careful bot
plays four years, and after every step the state's hash has to equal Go's.

## Contract

ACME has no linker: a game pulls files in with `!src "lib/still-loading-core/core/<file>.asm"` where it wants them, and
assembles from its own root: `core/rules.asm`, `core/screens.asm` and `core/wall.asm`, which pull in the rest, and one by
one `core/base/defs.asm`, `core/base/disk.asm`, `core/base/songs.asm`, `core/picture/*.asm`, `core/test/screen.asm` and
what it needs of `core/gen/`. The path is fixed: those three name
their files from `lib/still-loading-core/` on, so a plain `acme main.asm` is enough. Its Makefile has
`include lib/still-loading-core/still-loading-core.mk` and `$(STILL_LOADING_CORE_SRCS)` among the program's dependencies.
A new file of a window goes into the folder of its part, and its row into `core/screens.asm`.
[acmelib](https://git.teletypegames.org/libs/acmelib) lies beside it in `lib/acmelib/`: the chip and colour names,
`print_text`, `row_ptr`, `clear_screen`, `mul40lo` / `mul40hi`, `start_edge`, the tracker, the effects, the splash.

**Before `core/base/defs.asm`:** `SCREEN`, `COLRAM`, `COLOFF`, `BITMAP`, `STATE` (the year's state: `$780` bytes),
`DIM` (a faint text colour), `TEXTS` and `TEXTS_SIZE` (a language's texts),
`LOADBUF` and `LOADBUF_SIZE` (`$600` bytes: a saved year on its way in, or a picture from the disk), `JOY_UP` … `JOY_FIRE`, and the machine's own zero page
(`$31`, `$34`, `$35`, `$3e`, `$6d`, and `$91` up).

**Names:**

| Name | What |
|---|---|
| `BORDER` | the border colour's register |
| `SEED_TIMER` | a register that never stands still: with `RASTER_LINE` a new year's seed |
| `RASTER_LINE` | the raster line, its low byte: `picture_off` waits for it |
| `KEY_BACK`, `KEY_RETURN` | the PETSCII of "back" and return |
| `HUBKEEP` | 1200 bytes: the colours of the garage's picture, for when a window closes |
| `CATSAVE` | 48 bytes: the cells of the cat as the picture has them |
| `HUB_YELLOW`, `HUB_BLUE`, `HUB_OFF`, `HUB_DAY`, `HUB_DAY_OFF` | colour codes in the garage's picture: the lamps, the PC's screen, a lamp that is out, a red day, a plain one |
| `INS_BASS`, `INS_LEAD`, `INS_BELL` | the songs' instruments |

**Macros** (defined after `defs.asm`, before the first code):

| Macro | What |
|---|---|
| `hub_draw` | draws the garage's picture from row `HUB_ROW` on, with `hub_year` between its halves (`pic_cells`, `pic_paint`) |
| `hub_tables` | the garage's tables: `pulse`, the eight colours of NEXT and MENU while they are chosen (none is 0), the fifth the brightest |
| `hub_peek`, `hub_peek_saved` | A = the bitmap's byte at `(ptr3),y`, the saved one at `(ptr2),y` (Y kept) |
| `hub_row` | the pointers to the colours of the picture's row X (Y kept) |
| `hub_recolour` | the cell in column Y: the colour code `tmp3` becomes another, `tmp4` = the two exclusive-ored (both codes in both halves of the byte; Y kept) |
| `disk_in`, `disk_out` | around the KERNAL's disk calls: the ROMs in, the raster interrupt out, and back |
| `disk_peek` | A = the RAM's byte at `(ptr1),y` while the ROMs are in |
| `text_mode_done` | the end of `text_mode`: wait until the whole screen shows text |

**Routines:** `read_key` (sets `key`, and `joynew` for return and the cursor keys), `pic_draw`, `pic_at`, `pic_loaded`, `band_set`, `rl_get` (the pictures), `pointer_show` (the white hand to the point `ui_hot`, its fingertip at `point_col` / `point_line`;
`HOT_NEXT` and `HOT_MENU` have none), `pointer_move` (every frame of the garage: it nods with `ui_flash`), `pointer_hide` (also when it is away), `sfx_play` with a table entry
for each `SFX_*`, and in `gfx/` the pictures `core/picture/table.asm` lists, `hub`, `year_digits` (ten characters, for the calendar on the wall), `cat` (eighteen: masks for the cat's four tails, four cells each, and its two shut eyes; `%11` keeps the picture's dots, `%00` makes them black), `glyph_t` and `glyph_g`.

**Characters:** a text character with `REVERSED` set is drawn reversed, the letters from `FIRST_ACCENT` on too.

**Input:** the game sets `joyb` (held) and `joynew` (pressed this frame); `read_repeat` turns the stick's fire into a
choice when it is released, or into `KEY_BACK` when it is held for `HOLD_FRAMES`. The return key chooses at once.

A name that is missing is an ACME error.

## License

MIT, see [LICENSE](LICENSE).
