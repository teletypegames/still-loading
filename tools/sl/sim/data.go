package sim

// The game's content that is the same in every year: people, stalls, money, the bench. What a year has of
// its own is its Edition (edition.go). The generator writes the same tables into gen/*.asm, so the 6502 and
// this reference read one source.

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

// ItemType is one kind of thing you can own.
type ItemType struct {
	Name  string
	Cat   int
	Size  int
	Base  int
	Grail bool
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
	{"Dutch Dirk", 1<<CatCart | 1<<CatDrive, 0, "carts, drives"},
	{"Amiga Annie", 1 << CatMachine, 0, "machines"},
	{"Sid Sally", 1 << CatChip, 0, "chips"},
	{"Tape Tom", 1<<CatSoftware | 1<<CatController, 0, "games, joysticks"},
	{"Modern Mia", 1 << CatModern, 1, "modern kit"},
	{"Old Janos", 0xff, 3, "anything rare"},
}

// CollectorJanos is the one who deals in grails.
const CollectorJanos = 5

// Family members of an event.
const (
	MemberSunshine  = 1
	MemberMirabelle = 2
	MemberBoth      = 3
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

// NumFixedFamily is how many of Family come every year.
const NumFixedFamily = 5

// FamilyDays are the days of the birthdays and the anniversary, the first of Family: 16 February, 22 September,
// 3 October (0 is 1 January; no edition is a leap year).
var FamilyDays = [3]int{46, 264, 275}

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

var StallNames = [NumStalls]string{"Grandpa Karl", "The box lady", "Retro Rudi", "Cable Charlie"}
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

var JobNames = [NumJobs]string{"Clean & test", "Recap board", "Retrobrite", "Swap chips"}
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
var BidderNames = [3]string{"Retro-Reggie", "Scalpr-9000", "Amiga-Annie"}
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
	{"Short", 3, 64, 5, 2, 4, 2},
	{"Normal", 5, 115, 10, 5, 9, 3},
	{"Long", 6, 170, 16, 8, 14, 3},
}

// MonthStart is the day of the year each month starts on: no edition is a leap year.
var MonthStart = [13]int{0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334, 365}

var MonthNames = [12]string{"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"}
var DayNames = [7]string{"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"}
