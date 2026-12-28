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
	{"golden c64",
		"germany, 1986: a million c64s sold.\nthe party guests got a gilded one.",
		"németország, 1986: egymillió eladott\nc64. az ünneplők aranyozottat\nkaptak."},
	{"c65 prototype",
		"the c64's heir, 1991. cancelled\nbefore it was ready; the last ones\nwere sold off with the furniture.",
		"a c64 utóda, 1991. leállították,\nmielőtt elkészült; az utolsókat a\nbútorokkal együtt árulták ki."},
	{"commodore lcd",
		"a portable from 1985. the buyers\nliked it. the company did not.",
		"hordozható gép 1985-ből. a vevőknek\ntetszett. a cégnek nem."},
	{"c900 prototype",
		"a unix machine from 1985. then came\nthe amiga, and this one stayed home.",
		"unixos gép 1985-ből. aztán jött az\namiga, és ez otthon maradt."},
	{"max machine",
		"japan, 1982: the c64's little sister.\n2k of memory, and no basic without\na cartridge.",
		"japán, 1982: a c64 kishúga. 2k\nmemória, basic pedig csak\nkártyáról."},
	{"pet 2001 chiclet",
		"1977: screen, tape and keyboard in\none case. the keys look like\nchewing gum, and feel like it.",
		"1977: képernyő, kazetta, billentyűzet\negy házban. a gombjai olyanok, mint\na rágógumi. tapintásra is."},
	{"amiga sidecar",
		"1986: a whole pc that docks to the\nside of an amiga 1000.",
		"1986: egy egész pc, ami egy amiga\n1000 oldalára csatlakozik."},
	{"sealed elite",
		"eight galaxies on one tape, and in\n40 years nobody has opened it.\nneither will you.",
		"nyolc galaxis egy kazettán, és 40\néve nem bontotta ki senki. te sem\nfogod."},
	{"kim-1",
		"1976: a computer on one bare board.\nsix red digits, 23 keys, 1k of\nmemory. everything began here.",
		"1976: egy számítógép egyetlen csupasz\nlapon. hat piros szám, 23 gomb, 1k\nmemória. itt kezdődött minden."},
	{"altair 8800",
		"1975: a kit of switches and lamps.\nno screen, no keyboard, 256 bytes.\nthe hobby was born with it.",
		"1975: építőkészlet, kapcsolók és\nlámpák. képernyő és billentyűzet\nnincs, 256 bájt van. innen a hobbi."},
	{"vic-1001",
		"japan, 1981: the vic-20 before it was\ncalled vic-20, with japanese signs on\nthe keys.",
		"japán, 1981: a vic-20, mielőtt vic-20\nlett volna, japán jelekkel a\ngombokon."},
	{"amiga 3000+",
		"1991: a stronger amiga 3000 with a\nsignal processor. a few boards were\nmade, then others decided.",
		"1991: egy erősebb amiga 3000, jel-\nfeldolgozó chippel. néhány lap\nkészült, aztán mások döntöttek."},
	{"amiga aaa board",
		"1993: the chips that were to save the\namiga. a test board, half of it\nworks. nobody finished it.",
		"1993: ezek a chipek mentették volna\nmeg az amigát. tesztlap, a fele\nműködik. nem fejezte be senki."},
	{"c64 number 1",
		"1982: the first one off the line. so\nsays the label. nobody can prove it,\nand nobody can prove it wrong.",
		"1982: az első a gyártósorról. így\nszól a címkéje. bizonyítani nem tudja\nsenki, cáfolni sem."},
	{"the last crt",
		"the last glass tube that was ever\nmade. it still takes a minute to\nwarm up. it is worth the wait.",
		"a legutolsó képcső, amit valaha\ngyártottak. még mindig egy percig\nmelegszik. megéri kivárni."},
	{"still loading disk",
		"a game about old machines, on a real\nfloppy. you put it in the drive.\nstill loading.",
		"egy játék a régi gépekről, igazi\nlemezen. beteszed a meghajtóba.\nmég mindig tölt."},
}
