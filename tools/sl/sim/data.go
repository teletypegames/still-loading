package sim

// The game's content: items, people, family and work events, news. The generator writes the
// same tables into gen/*.asm, so the 6502 and this reference read one source.

// Item categories (an index into the trend table).
const (
	CatMachine = iota
	CatDrive
	CatMonitor
	CatCart
	CatChip
	CatController
	CatSoftware
	CatModern
	NumCats
)

// CatNames are the short names on the status bar's trend line.
var CatNames = [NumCats]string{"c64s", "drives", "monitors", "carts", "chips", "joys", "games", "modern"}

// ItemType is one kind of thing you can own.
type ItemType struct {
	Name  string
	Cat   int
	Size  int
	Base  int
	Grail bool
}

// Items: the first NumCommon are the everyday stock, then the grails.
var Items = []ItemType{
	{"c64 breadbin", CatMachine, 3, 90, false},
	{"c64c", CatMachine, 3, 110, false},
	{"c64 aldi", CatMachine, 3, 130, false},
	{"sx-64", CatMachine, 3, 450, false},
	{"c128", CatMachine, 3, 160, false},
	{"c128d", CatMachine, 4, 260, false},
	{"vic-20", CatMachine, 3, 70, false},
	{"c16", CatMachine, 2, 60, false},
	{"plus/4", CatMachine, 3, 90, false},
	{"amiga 500", CatMachine, 3, 150, false},
	{"amiga 1200", CatMachine, 3, 300, false},
	{"c64 games system", CatMachine, 3, 400, false},
	{"1541", CatDrive, 2, 50, false},
	{"1541-ii", CatDrive, 2, 80, false},
	{"1571", CatDrive, 2, 90, false},
	{"1581", CatDrive, 2, 160, false},
	{"datasette 1530", CatDrive, 1, 25, false},
	{"1702 monitor", CatMonitor, 4, 120, false},
	{"1701 monitor", CatMonitor, 4, 140, false},
	{"1084s monitor", CatMonitor, 4, 180, false},
	{"action replay 6", CatCart, 1, 90, false},
	{"final cart. iii", CatCart, 1, 110, false},
	{"epyx fastload", CatCart, 1, 40, false},
	{"easyflash 3", CatCart, 1, 90, false},
	{"kung fu flash", CatCart, 1, 60, false},
	{"magic desk", CatCart, 1, 30, false},
	{"sid 6581", CatChip, 0, 120, false},
	{"sid 8580", CatChip, 0, 90, false},
	{"vic-ii 6569", CatChip, 0, 60, false},
	{"pla 906114", CatChip, 0, 30, false},
	{"competition pro", CatController, 1, 35, false},
	{"quickshot ii", CatController, 1, 15, false},
	{"speedking", CatController, 1, 30, false},
	{"1351 mouse", CatController, 1, 40, false},
	{"boulder dash", CatSoftware, 1, 30, false},
	{"impossible mission", CatSoftware, 1, 35, false},
	{"maniac mansion", CatSoftware, 1, 45, false},
	{"last ninja 2", CatSoftware, 1, 40, false},
	{"geos 2.0", CatSoftware, 1, 35, false},
	{"turrican ii", CatSoftware, 1, 40, false},
	{"ultimate 64", CatModern, 1, 280, false},
	{"c64 ultimate", CatModern, 2, 300, false},
	{"sd2iec", CatModern, 1, 40, false},
	{"1541 ultimate ii+", CatModern, 1, 180, false},
	// the grails
	{"golden c64", CatMachine, 3, 1400, true},
	{"c65 prototype", CatMachine, 3, 2500, true},
	{"commodore lcd", CatMachine, 2, 2200, true},
	{"c900 prototype", CatMachine, 4, 1800, true},
	{"max machine", CatMachine, 2, 900, true},
	{"pet 2001 chiclet", CatMachine, 4, 1100, true},
	{"amiga sidecar", CatDrive, 3, 900, true},
	{"sealed elite", CatSoftware, 1, 600, true},
}

// NumCommon is the number of everyday item types; the grails follow them.
const NumCommon = 44

// NumGrails is the size of the grail pool.
const NumGrails = 8

// CondPct is the value of a condition, in percent: broken, poor, fair, good, mint.
var CondPct = [5]int{15, 35, 60, 85, 100}

// CondNames are shown in lists.
var CondNames = [5]string{"wreck", "poor", "fair", "good", "mint"}

// Collectors call about trades. Interests are a category mask.
type Collector struct {
	Name     string
	Likes    int // bit per category
	MinRep   int
	Interest string
}

var Collectors = []Collector{
	{"dutch dirk", 1<<CatCart | 1<<CatDrive, 0, "carts, drives"},
	{"amiga annie", 1 << CatMachine, 0, "machines"},
	{"sid sally", 1 << CatChip, 0, "chips"},
	{"tape tom", 1<<CatSoftware | 1<<CatController, 0, "games, joysticks"},
	{"modern mia", 1 << CatModern, 1, "modern kit"},
	{"old janos", 0xff, 3, "anything rare"},
}

// CollectorJanos is the one who deals in grails.
const CollectorJanos = 5

// Family members of an event.
const (
	MemberAlex = 1
	MemberLili = 2
	MemberBoth = 3
)

// FamilyEvent kinds: a presence event happens on its day; a request asks yes or no.
const (
	FamPresence = 0
	FamRequest  = 1
)

type FamilyEvent struct {
	Title  string
	Member int
	Kind   int
	Cost   int
	Line   string // what they say
}

// The first five are the fixed ones of every year.
var Family = []FamilyEvent{
	{"alex's birthday", MemberAlex, FamPresence, 40, "\"just us tonight. no cables.\""},
	{"lili's birthday", MemberLili, FamPresence, 50, "\"will you come to my party?\""},
	{"anniversary", MemberAlex, FamPresence, 60, "\"table for two at eight.\""},
	{"summer holiday", MemberBoth, FamPresence, 300, "\"the lake house, all three of us.\""},
	{"christmas eve", MemberBoth, FamPresence, 120, "\"phones and soldering irons off.\""},
	{"lili's school play", MemberLili, FamPresence, 0, "\"you promised you'd come.\""},
	{"parents' evening", MemberLili, FamPresence, 0, "\"the teacher wants both of us.\""},
	{"grandparents visit", MemberBoth, FamPresence, 30, "\"they drive four hours for this.\""},
	{"lili is sick", MemberLili, FamPresence, 10, "\"can you stay home with me?\""},
	{"lili's football match", MemberLili, FamPresence, 0, "\"i'm in goal this time!\""},
	{"lili's science fair", MemberLili, FamPresence, 15, "\"my volcano needs an assistant.\""},
	{"dinner with friends", MemberAlex, FamPresence, 40, "\"they keep asking where you are.\""},
	{"zoo trip", MemberBoth, FamRequest, 45, "\"lili wants the penguins. sunday?\""},
	{"garden day", MemberAlex, FamRequest, 0, "\"the hedge won't cut itself.\""},
	{"camping weekend", MemberBoth, FamRequest, 40, "\"tent, stars, no wifi. yes?\""},
	{"movie night", MemberBoth, FamRequest, 15, "\"popcorn's ready. coming?\""},
}

// NumFixedFamily is how many of Family come every year.
const NumFixedFamily = 5

// Work events.
const (
	WorkOvertime = 0 // a weekday offer: money or an evening at home
	WorkDeadline = 1 // a Saturday at the office, or a cut bonus
)

type WorkEvent struct {
	Title string
	Kind  int
	Line  string
}

var Work = []WorkEvent{
	{"overtime offer", WorkOvertime, "\"stay late all week? +150.\""},
	{"weekend deadline", WorkDeadline, "\"the release ships monday. be here.\""},
	{"server migration", WorkOvertime, "\"night shift thursday? +150.\""},
	{"audit saturday", WorkDeadline, "\"the auditors come saturday.\""},
}

// OvertimePay is what an overtime offer pays.
const OvertimePay = 150

// DeadlinePenalty is what a missed weekend deadline costs.
const DeadlinePenalty = 100

// News effects.
const (
	NewsTrend  = 0 // A: category, B: signed change of the trend
	NewsFakes  = 1 // B: weeks of the fake wave
	NewsMarket = 2 // an extra flea market in a few days
	NewsCash   = 3 // B: signed cash, x5
)

type News struct {
	Lines  [3]string
	Effect int
	A, B   int
	Real   bool // names a real company: the effect must not be negative
	Tag    string
}

var NewsList = []News{
	{[3]string{"influencer \"retrochad\" unboxes", "a datasette live.", "two million viewers."}, NewsTrend, CatDrive, 60, false, "drives ^^"},
	{[3]string{"scalper bots corner the sid", "market. 6581s vanish in", "minutes."}, NewsTrend, CatChip, 50, false, "chips ^^"},
	{[3]string{"ai fakes flood bidbox:", "\"mint\" c64s that never", "existed."}, NewsFakes, 0, 4, false, "fakes x2"},
	{[3]string{"subscription emulator", "launches: \"your childhood,", "4.99 a month\"."}, NewsTrend, CatMachine, 15, false, "c64s ^"},
	{[3]string{"a new c64-compatible machine", "ships to happy buyers", "worldwide."}, NewsTrend, CatModern, 30, true, "modern ^"},
	{[3]string{"heatwave: everyone is", "retrobriting on the", "balcony."}, NewsTrend, CatMachine, -10, false, "c64s v"},
	{[3]string{"the local retro club", "announces a surprise", "swap meet."}, NewsMarket, 0, 0, false, "market!"},
	{[3]string{"\"cartridge hoarder\" dumps", "2000 carts on bidbox", "at once."}, NewsTrend, CatCart, -35, false, "carts vv"},
	{[3]string{"a museum opens a commodore", "wing. visitors queue", "around the block."}, NewsTrend, CatMachine, 25, true, "c64s ^"},
	{[3]string{"retro youtuber declares", "joysticks \"the new vinyl\".", ""}, NewsTrend, CatController, 50, false, "joys ^^"},
	{[3]string{"tax refund arrives.", "alex says: \"half of it is", "mine.\""}, NewsCash, 0, 20, false, "+100"},
	{[3]string{"crypto bros discover", "boxed games. prices", "go silly."}, NewsTrend, CatSoftware, 45, false, "games ^^"},
	{[3]string{"chip fab rumour: \"new old", "stock\" sids turn out to", "be relabelled."}, NewsFakes, 0, 3, false, "fakes x2"},
	{[3]string{"monitor shipping costs", "triple. nobody wants", "a 1084s by post."}, NewsTrend, CatMonitor, -30, false, "monitors vv"},
	{[3]string{"a classic game gets a", "loving re-release.", "the originals sell too."}, NewsTrend, CatSoftware, 20, true, "games ^"},
	{[3]string{"\"fpga is cheating\" thread", "hits 4000 replies.", "modern kit sales dip."}, NewsTrend, CatModern, -25, false, "modern v"},
	{[3]string{"the car needs new tyres.", "", ""}, NewsCash, 0, -36, false, "-180"},
	{[3]string{"a demo party is", "announced. everyone wants", "real drives again."}, NewsTrend, CatDrive, 25, false, "drives ^"},
	{[3]string{"flea market in the next", "town moves to saturday.", ""}, NewsMarket, 0, 0, false, "market!"},
	{[3]string{"amiga fans out-bid c64", "fans for the first time.", "the forums burn."}, NewsTrend, CatMachine, 20, false, "c64s ^"},
	{[3]string{"a big retro magazine", "runs a cartridge special.", ""}, NewsTrend, CatCart, 30, true, "carts ^"},
	{[3]string{"washing machine breaks.", "alex: \"that comes first.\"", ""}, NewsCash, 0, -50, false, "-250"},
	{[3]string{"\"sealed\" games on bidbox", "turn out to be shrink-", "wrapped at home."}, NewsFakes, 0, 4, false, "fakes x2"},
	{[3]string{"joystick repair kits sell", "out. broken sticks are", "worth less."}, NewsTrend, CatController, -20, false, "joys v"},
}

// Expo days: Saturdays in April, July and October; each has a theme category.
var ExpoDays = [3]int{106, 197, 281}
var ExpoThemes = [3]int{CatMachine, CatCart, CatSoftware}
var ExpoNames = [3]string{"spring retro expo", "summer cart fair", "autumn games show"}

// ExpoFee is the booth fee.
const ExpoFee = 80

// Stall kinds at a flea market.
const (
	StallGrandpa = 0
	StallBoxLady = 1
	StallDealer  = 2
	StallCable   = 3
	NumStalls    = 4
)

var StallNames = [NumStalls]string{"grandpa karl", "the box lady", "retro rudi", "cable charlie"}
var StallBlurbs = [NumStalls]string{"old computers", "mystery boxes", "dealer, pricey", "parts and carts"}

// StallAsk is the ask in percent of the true value; StallMin the lowest the seller takes, in
// percent of the first ask.
var StallAsk = [NumStalls]int{70, 0, 130, 90}
var StallMin = [NumStalls]int{70, 0, 88, 80}

// StallCats is a category mask of what a stall sells.
var StallCats = [NumStalls]int{
	1<<CatMachine | 1<<CatDrive | 1<<CatMonitor | 1<<CatSoftware,
	0,
	0xff,
	1<<CatCart | 1<<CatChip | 1<<CatController,
}

// Money and limits.
const (
	StartCash     = 500
	Allowance     = 350
	BoxPrice      = 15
	StandFee      = 15
	ConsentLimit  = 300
	GarageCost    = 250
	SpaceStart    = 24
	SpaceExtended = 32
	MaxItems      = 40
	NumListings   = 5
	MaxStand      = 4
	MaxExpo       = 6
	GrailBonus    = 500
	AllGrailBonus = 1000
)

// Bench jobs.
const (
	JobClean = iota
	JobRecap
	JobRetro
	JobChip
	NumJobs
)

var JobNames = [NumJobs]string{"clean & test", "recap board", "retrobrite", "swap chips"}
var JobCost = [NumJobs]int{0, 18, 6, 40}
var JobDays = [NumJobs]int{1, 3, 4, 1}

// JobCats is the category mask a job works on.
var JobCats = [NumJobs]int{
	0xff,
	1<<CatMachine | 1<<CatDrive | 1<<CatMonitor | 1<<CatModern,
	1<<CatMachine | 1<<CatDrive | 1<<CatMonitor,
	1 << CatMachine,
}

// Bots on BidBox.
var BidderNames = [3]string{"retro-reggie", "scalpr-9000", "amiga-annie"}
var BidderBlurbs = [3]string{"collector, careful", "bot, snipes late", "collector, all in"}

// Year lengths: grails, markets' chance (of 255) per Saturday, random family, work and news events.
type Length struct {
	Name    string
	Grails  int
	Market  int
	Family  int
	Work    int
	NewsN   int
	Appears int
}

var Lengths = [3]Length{
	{"short", 3, 64, 5, 2, 4, 2},
	{"normal", 5, 115, 10, 5, 9, 3},
	{"long", 6, 170, 16, 8, 14, 3},
}

// Month starts (day of the year, 2027 is not a leap year) and the first Monday (4 Jan).
var MonthStart = [13]int{0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334, 365}

const FirstMonday = 3

var MonthNames = [12]string{"jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"}
var DayNames = [7]string{"mon", "tue", "wed", "thu", "fri", "sat", "sun"}
