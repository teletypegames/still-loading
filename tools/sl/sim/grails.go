package sim

// Grail is a rarity of one or more editions. Its picture and its story are a file on the disk; the showcase
// keeps a bit for each.
type Grail struct {
	Name      string
	Story     string // up to three rows
	Hungarian string // the story in Hungarian; the name is in the language files
}

// GrailList is every grail there is; the place in it is the number of the file and of the showcase's bit.
var GrailList = []Grail{
	{"Golden C64",
		"Germany, 1986: a million C64s sold.\nThe party guests got a gilded one.",
		"Németország, 1986: egymillió eladott\nC64. Az ünneplők aranyozottat\nkaptak."},
	{"C65 prototype",
		"The C64's heir, 1991. Cancelled\nbefore it was ready; the last ones\nwere sold off with the furniture.",
		"A C64 utóda, 1991. Leállították,\nmielőtt elkészült; az utolsókat a\nbútorokkal együtt árulták ki."},
	{"Commodore LCD",
		"A portable from 1985. The buyers\nliked it. The company did not.",
		"Hordozható gép 1985-ből. A vevőknek\ntetszett. A cégnek nem."},
	{"C900 prototype",
		"A Unix machine from 1985. Then came\nthe Amiga, and this one stayed home.",
		"Unixos gép 1985-ből. Aztán jött az\nAmiga, és ez otthon maradt."},
	{"MAX Machine",
		"Japan, 1982: the C64's little sister.\n2K of memory, and no BASIC without\na cartridge.",
		"Japán, 1982: a C64 kishúga. 2K\nmemória, BASIC pedig csak\nkártyáról."},
	{"PET 2001 chiclet",
		"1977: screen, tape and keyboard in\none case. The keys look like\nchewing gum, and feel like it.",
		"1977: képernyő, kazetta, billentyűzet\negy házban. A gombjai olyanok, mint\na rágógumi. Tapintásra is."},
	{"Amiga Sidecar",
		"1986: a whole PC that docks to the\nside of an Amiga 1000.",
		"1986: egy egész PC, ami egy Amiga\n1000 oldalára csatlakozik."},
	{"Sealed Elite",
		"Eight galaxies on one tape, and in\n40 years nobody has opened it.\nNeither will you.",
		"Nyolc galaxis egy kazettán, és 40\néve nem bontotta ki senki. Te sem\nfogod."},
	{"KIM-1",
		"1976: a computer on one bare board.\nSix red digits, 23 keys, 1K of\nmemory. Everything began here.",
		"1976: egy számítógép egyetlen csupasz\nlapon. Hat piros szám, 23 gomb, 1K\nmemória. Itt kezdődött minden."},
	{"Altair 8800",
		"1975: a kit of switches and lamps.\nNo screen, no keyboard, 256 bytes.\nThe hobby was born with it.",
		"1975: építőkészlet, kapcsolók és\nlámpák. Képernyő és billentyűzet\nnincs, 256 bájt van. Innen a hobbi."},
	{"VIC-1001",
		"Japan, 1981: the VIC-20 before it was\ncalled VIC-20, with Japanese signs on\nthe keys.",
		"Japán, 1981: a VIC-20, mielőtt VIC-20\nlett volna, japán jelekkel a\ngombokon."},
	{"Amiga 3000+",
		"1991: a stronger Amiga 3000 with a\nsignal processor. A few boards were\nmade, then others decided.",
		"1991: egy erősebb Amiga 3000, jel-\nfeldolgozó chippel. Néhány lap\nkészült, aztán mások döntöttek."},
	{"Amiga AAA board",
		"1993: the chips that were to save the\nAmiga. A test board, half of it\nworks. Nobody finished it.",
		"1993: ezek a chipek mentették volna\nmeg az Amigát. Tesztlap, a fele\nműködik. Nem fejezte be senki."},
	{"C64 number 1",
		"1982: the first one off the line. So\nsays the label. Nobody can prove it,\nand nobody can prove it wrong.",
		"1982: az első a gyártósorról. Így\nszól a címkéje. Bizonyítani nem tudja\nsenki, cáfolni sem."},
	{"The last CRT",
		"The last glass tube that was ever\nmade. It still takes a minute to\nwarm up. It is worth the wait.",
		"A legutolsó képcső, amit valaha\ngyártottak. Még mindig egy percig\nmelegszik. Megéri kivárni."},
	{"Still Loading disk",
		"A game about old machines, on a real\nfloppy. You put it in the drive.\nStill loading.",
		"Egy játék a régi gépekről, igazi\nlemezen. Beteszed a meghajtóba.\nMég mindig tölt."},
}
