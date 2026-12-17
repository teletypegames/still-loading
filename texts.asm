; -----------------------------------------------------------
; texts.asm - the screens' words (screen codes, zero-ended);
; the game's content (items, people, news) is gen/data.asm
; -----------------------------------------------------------

; ---- the intro's bytes ----
washphase: !byte 0
rtmp:      !byte 0
curbits:   !byte 0
bitcnt:    !byte 0
introt:    !byte 0
g8row:     !byte 0
g8col:     !byte 0

; ---- small words ----
txt_unknown: !scr "???", 0
txt_ok:      !scr "ok ", 0
txt_miss:    !scr "-- ", 0
txt_yes:     !scr "yes", 0
txt_no:      !scr "no", 0
txt_back:    !scr "back", 0
txt_continue: !scr "continue", 0
txt_nothing: !scr "nothing here.", 0
txt_of3:     !scr " of 3", 0
txt_arrow:   !scr " -> ", 0
txt_mark:    !scr "[x]", 0
txt_have:    !scr "[x] ", 0
txt_havenot: !scr "[ ] ", 0
txt_fake:    !scr "fake!", 0
txt_boxed:   !scr "boxed", 0
txt_boxed2:  !scr "  boxed", 0
txt_bargain: !scr " (!)", 0
txt_2027:    !scr "2027", 0
txt_space:   !scr "space ", 0
txt_rep:     !scr "  rep ", 0
txt_grails:  !scr "grails ", 0
txt_hot:     !scr "hot ", 0
txt_cold:    !scr "cold ", 0
txt_paid:    !scr "you paid ", 0
txt_cash_space: !scr "space in the garage ", 0
txt_famlately: !scr "family lately:  ", 0
txt_consent: !scr "consent for big buys: ", 0
txt_rumour:  !scr " - rumour!", 0
txt_closed:  !scr "not here today", 0
txt_bought:  !scr "sold", 0
txt_final:   !scr " final", 0
txt_insult:  !scr " no!", 0
txt_cant:    !scr "not possible now.", 0
txt_cant_bid: !scr "no: cash, room, or alex says no >300.", 0
txt_cant_job: !scr "no: the bench is busy or no cash.", 0
txt_cant_ext: !scr "no: $250, and alex has to agree.", 0
txt_cant_expo: !scr "no: $80 and at least one item.", 0
txt_loc_bench:  !scr "bench", 0
txt_loc_listed: !scr "bidbox", 0
txt_loc_expo:   !scr "expo", 0

; ---- the queue's events ----
txt_ev_none:   !byte 0
txt_ev_month:  !scr "month end", 0
txt_ev_market: !scr "flea market", 0
txt_ev_expo:   !byte 0
txt_ev_auc:    !scr "auction: ", 0
txt_ev_sale:   !scr "selling: ", 0
txt_ev_bench:  !scr "bench: ", 0
txt_ev_end:    !scr "new year's eve", 0

; ---- titles ----
txt_t_none:    !byte 0
txt_t_month:   !scr "end of", 0
txt_t_force:   !scr "in debt: sell at 60%", 0
txt_t_rumour:  !scr "the forums are buzzing", 0
txt_t_clash:   !scr "two places at once", 0
txt_t_market:  !scr "flea market", 0
txt_t_stall:   !byte 0
txt_t_haggle:  !scr "haggling with", 0
txt_t_box:     !scr "the box lady", 0
txt_t_exres:   !scr "expo day", 0
txt_t_auction: !scr "bidbox - auction closing", 0
txt_t_sale:    !scr "bidbox - your sale", 0
txt_t_bench:   !scr "workbench", 0
txt_t_trade:   !scr "phone - trade offer", 0
txt_t_family:  !scr "family", 0
txt_t_work:    !scr "work", 0
txt_t_end:     !scr "31 december 2027", 0
txt_t_bidbox:  !scr "bidbox - auctions", 0
txt_t_bid:     !scr "bidbox - your bid", 0
txt_t_sell:    !scr "bidbox - sell an item", 0
txt_t_solder:  !scr "solder it yourself", 0
txt_t_shelf:   !scr "shelf & garage", 0
txt_t_phone:   !scr "phone", 0
txt_t_expo:    !scr "retro expo - your booth", 0
txt_t_car:     !scr "car - flea markets", 0
txt_t_cal:     !scr "calendar", 0
txt_t_year:    !scr "1 january 2027", 0
txt_t_records: !scr "hall of records", 0
txt_t_story:   !scr "story", 0
txt_t_credits: !scr "credits", 0

; ---- the hub ----
txt_hot0: !scr "poster: the next retro expo", 0
txt_hot1: !scr "calendar: next event", 0
txt_hot2: !scr "shelf & grails", 0
txt_hot3: !scr "phone: trades", 0
txt_hot4: !scr "pc: bidbox auctions", 0
txt_hot5: !scr "workbench", 0
txt_hot6: !scr "car: flea markets", 0
txt_hub_help: !scr "joystick: move  fire: open  n: next", 0

; ---- the month's end ----
txt_m_allow:  !scr "household leftover", 0
txt_m_in:     !scr "money in", 0
txt_m_out:    !scr "money out", 0
txt_m_cash:   !scr "cash", 0
txt_m_coll:   !scr "collection (estimate) ", 0
txt_m_debt:   !scr "you are in debt.", 0
txt_m_debt2:  !scr "something has to go, at 60%.", 0
txt_m_sell:   !scr "choose what to sell", 0

; ---- news, rumours ----
txt_wire:  !scr ">>> retro wire <<<", 0
txt_rum1:  !scr "a grail just went up on bidbox:", 0
txt_rum2:  !scr "a collector's bot will chase it.", 0
txt_rum3:  !scr "five days. it starts at ", 0

; ---- a clash ----
txt_clash:     !scr "! clash !", 0
txt_cl_two:    !scr "two things on the same day:", 0
txt_cl_a:      !scr "[a] ", 0
txt_cl_b:      !scr "[b] ", 0
txt_cl_goa:    !scr "go to [a]", 0
txt_cl_gob:    !scr "go to [b]", 0
txt_cl_dawn:   !scr "the market at dawn, then family", 0
txt_cl_dawn2:  !scr "(fewer stalls, you may be late)", 0
txt_cl_market: !scr "stalls, finds, haggling.", 0
txt_cl_expo:   !scr "your booth is booked.", 0

; ---- the market ----
txt_mk_dawn:    !scr "at dawn: only two stalls are up.", 0
txt_mk_late:    !scr "and later... you were late at home.", 0
txt_mk_ontime:  !scr "and you made it home in time.", 0
txt_mk_stalls:  !scr "stalls", 0
txt_mk_stand:   !scr "your stand: ", 0
txt_mk_nostand: !scr "not booked", 0
txt_mk_sold:    !scr " sold for ", 0
txt_mk_back:    !scr " came back: fakes. refunded.", 0
txt_mk_leave:   !scr "leave the market", 0
txt_st_head:    !scr "item             cond    asks", 0
txt_box_junk:   !scr "the box: cables. only cables.", 0
txt_box_find:   !scr "the box: ", 0
txt_box1:       !scr "mystery boxes, $15 each.", 0
txt_box2:       !scr "mostly cables. sometimes...", 0
txt_box3:       !scr "unknown condition, untested.", 0
txt_box_buy:    !scr "buy a box ($15)", 0

; ---- haggling ----
txt_hg_item:   !scr "item     ", 0
txt_hg_cond:   !scr "cond     ", 0
txt_hg_asks:   !scr "asks     ", 0
txt_hg_est:    !scr "estimate ", 0
txt_hg_round:  !scr "round ", 0
txt_hg_deal:   !scr "deal! it is yours.", 0
txt_hg_final:  !scr "final price. take it or leave it.", 0
txt_hg_insult: !scr "insulted. he will not sell to you.", 0
txt_hg_down:   !scr "he thinks... and comes down a bit.", 0
txt_hg_cant:   !scr "no: cash, room, or alex says no.", 0
txt_hg_offer:  !scr "offer ", 0
txt_hg_pay:    !scr "pay what he asks", 0
txt_hg_walk:   !scr "walk away", 0

; ---- the expo's day ----
txt_ex_tickets: !scr "tickets and tips  ", 0
txt_ex_rep:     !scr "reputation        ", 0
txt_ex_lili:    !scr "lili ran the table. +25%.", 0
txt_ex_back:    !scr "your items are back on the shelf.", 0

; ---- auctions, sales ----
txt_au_won:     !scr "you won!", 0
txt_au_price:   !scr "price ", 0
txt_au_fee:     !scr " + 5% fee", 0
txt_au_fee2:    !scr " after the 5% fee", 0
txt_au_cur:     !scr "current bid ", 0
txt_au_by:      !scr " by ", 0
txt_au_max:     !scr "your max    ", 0
txt_au_last:    !scr "last minute. the bot is still here.", 0
txt_au_raise:   !scr "raise to ", 0
txt_au_letgo:   !scr "let it go", 0
txt_au_feenote: !scr "the winner pays 5% on top.", 0
txt_au_lost:    !scr "outbid. somebody wanted it more.", 0
txt_au_fail:    !scr "you won, but could not pay.", 0
txt_au_fail2:   !scr "the seller left a bad rating.", 0
txt_sa_unsold:  !scr "best offer under your reserve: ", 0
txt_sa_back:    !scr "it is back on your shelf.", 0
txt_sa_sold:    !scr "sold for ", 0
txt_sa_refund:  !scr "the buyer found out it is fake.", 0
txt_sa_refund2: !scr "money back, and a bad rating.", 0

; ---- the bench ----
txt_br_worse:  !scr "ouch. it got worse.", 0
txt_br_same:   !scr "no change.", 0
txt_br_now:    !scr "worth now about ", 0
txt_br_fake:   !scr "and on the bench you see it:", 0
txt_br_fake2:  !scr "a fake. a good one, but a fake.", 0
txt_bn_on:     !scr "on the bench: ", 0
txt_bn_ready:  !scr "ready on ", 0
txt_bn_pick:   !scr "what goes on the bench?", 0
txt_bn_item:   !scr "on the bench: ", 0
txt_job_head:  !scr "job              cost  days  note", 0
txt_bn_solder: !scr "recap: solder it yourself ($8)", 0
txt_bn_note1:  !scr "clean & test tells the condition", 0
txt_bn_note2:  !scr "and spots fakes. retrobrite works", 0
txt_bn_note3:  !scr "best in the summer sun.", 0
txt_so1:       !scr "three joints. fire when the iron", 0
txt_so2:       !scr "is on the pad. miss and it gets", 0
txt_so3:       !scr "worse; three hits and it shines.", 0
txt_so_joint:  !scr "joint ", 0
txt_so_hits:   !scr "   hits ", 0
txt_so_done:   !scr "done. hits: ", 0

; ---- BidBox ----
txt_bb_head:    !scr "  item             cond   bid  ends", 0
txt_bb_gone:    !scr "-- closed --", 0
txt_bb_sell:    !scr "sell an item", 0
txt_bb_seller:  !scr "bidder: ", 0
txt_bb_trend:   !scr "trend    ", 0
txt_bb_untested: !scr "untested: the condition is a guess.", 0
txt_bb_cheap:   !scr "(!) suspiciously cheap.", 0
txt_bb_start:   !scr "starts at ", 0
txt_bb_ends:    !scr "ends     ", 0
txt_bb_max:     !scr "your max bid", 0
txt_bb_place:   !scr "place the bid", 0
txt_bb_note:    !scr "left/right: amount. over $300", 0
txt_bb_note2:   !scr "alex has to agree.", 0
txt_list_head:  !scr "  item              cond        est.", 0
txt_sl_reserve: !scr "reserve", 0
txt_sl_list:    !scr "list it for a week", 0
txt_sl_note:    !scr "under the reserve it comes back.", 0
txt_sl_note2:   !scr "bidbox keeps 5%.", 0

; ---- the shelf ----
txt_sh_grails:  !scr "the grails of 2027", 0
txt_sh_browse:  !scr "browse the collection", 0
txt_sh_extend:  !scr "extend the garage: $250, +8 space", 0
txt_shelf_head: !scr "  item              cond  where  est.", 0
txt_sh_sell:    !scr "sell it on bidbox", 0
txt_sh_bench:   !scr "put it on the bench", 0
txt_sh_call:    !scr "ask around who wants it", 0

; ---- the phone ----
txt_ph_contacts: !scr "contacts       wants          rep", 0
txt_ph_rep:      !scr "your reputation: ", 0
txt_ph_call:     !scr "call around about an item", 0
txt_ph_which:    !scr "which item?", 0
txt_ph_callback: !scr " will call you back.", 0
txt_ph_nobody:   !scr "nobody wants that one. yet.", 0
txt_tr_from:     !scr "from  ", 0
txt_tr_gives:    !scr "gives ", 0
txt_tr_yougive:  !scr "wants ", 0
txt_tr_plus:     !scr "and pays you ", 0
txt_tr_youpay:   !scr "you pay ", 0
txt_tr_grail:    !scr "a grail of the year!", 0
txt_tr_better:   !scr "fine. a better deal.", 0
txt_tr_cant:     !scr "you cannot take it: cash, room, alex.", 0
txt_tr_accept:   !scr "accept", 0
txt_tr_counter:  !scr "ask for a better deal", 0
txt_tr_decline:  !scr "decline", 0
txt_tr_hungup:   !scr "they hung up.", 0

; ---- family, work ----
txt_fa_there:  !scr "you were there.", 0
txt_fa_spent:  !scr "spent ", 0
txt_fr_cost:   !scr "it costs ", 0
txt_fr_yes:    !scr "yes, of course", 0
txt_fr_no:     !scr "not this time", 0
txt_ot_note:   !scr "+$150, and the evenings are gone.", 0
txt_ot_yes:    !scr "take the money", 0
txt_ot_no:     !scr "go home in time", 0
txt_dl_done:   !scr "a saturday at the office. done.", 0

; ---- the expo booking ----
txt_eo_none:   !scr "no more expos this year.", 0
txt_eo_theme:  !scr "theme: ", 0
txt_eo_fee:    !scr "booth $80, a table for six items", 0
txt_eo_booked: !scr "booked. on the table:", 0
txt_eo_table:  !scr "on the table:", 0
txt_eo_choose: !scr "choose the items", 0
txt_eo_book:   !scr "book the booth ($80)", 0
txt_eo_note:   !scr "a c64 + drive + monitor draws crowds", 0
txt_eo_pick:   !scr "fire: on / off the table (six)", 0

; ---- the car ----
txt_car_next:      !scr "the next flea markets", 0
txt_car_clash:     !scr "  clash!", 0
txt_car_stand:     !scr "your stand: ", 0
txt_car_booked:    !scr "booked", 0
txt_car_notbooked: !scr "not booked ($15)", 0
txt_car_marked:    !scr "items for sale: ", 0
txt_car_of4:       !scr " of 4", 0
txt_car_choose:    !scr "choose items for the stand", 0
txt_car_book:      !scr "book a stand ($15)", 0
txt_car_note:      !scr "the stand sells at the next market", 0
txt_car_note2:     !scr "you go to. lili sells better.", 0
txt_car_pick:      !scr "fire: on / off the stand (four)", 0

; ---- the calendar ----
txt_cal_head:  !scr " mo   tu   we   th   fr   sa   su", 0
txt_cal_key:   !scr "a auction m market f family j job", 0
txt_cal_next:  !scr "next event", 0
txt_cal_month: !scr "next month", 0

; ---- the title ----
txt_logo:       !scr "s t i l l   l o a d i n g", 0
txt_tagline:    !scr "a retro life in 2027", 0
txt_ti_new:     !scr "new year", 0
txt_ti_records: !scr "hall of records", 0
txt_ti_story:   !scr "story", 0
txt_ti_credits: !scr "credits", 0
txt_ti_length:  !scr "year length:", 0
txt_ti_copy:    !scr "(c) teletype games", 0
txt_ti_loading: !scr "loading...      ", 0
txt_ti_still:   !scr "still loading...", 0

; ---- a new year ----
txt_yc1: !scr "a new year. a hobby that costs money.", 0
txt_yc2: !scr "a family that wants you at home.", 0
txt_yc3: !scr "the grails you dream of this year:", 0
txt_yc4: !scr "buy, fix, trade and show old machines", 0
txt_yc5: !scr "to fund the collection.", 0
txt_yc6: !scr "but alex and lili are there too.", 0
txt_yc7: !scr "don't miss what matters.", 0
txt_yc_go: !scr "into the garage", 0

; ---- the year's end ----
txt_es_over:   !scr "the year is over. still loading...", 0
txt_es_broke:  !scr "the money ran out. the year is over.", 0
txt_es_coll:   !scr "collection (year end)", 0
txt_es_x500:   !scr "  x $500", 0
txt_es_all:    !scr "all of them: +$1000", 0
txt_es_score:  !scr "score", 0
txt_es_record: !scr "record ", 0
txt_es_home:   !scr "...and at home", 0
txt_es_new:    !scr "a new record! your name:", 0
txt_ro_empty:  !scr "-", 0
txt_ro_grails: !scr " grails", 0

; ---- tables ----
tx_monthname_lo: !byte <tm0, <tm1, <tm2, <tm3, <tm4, <tm5, <tm6, <tm7, <tm8, <tm9, <tm10, <tm11
tx_monthname_hi: !byte >tm0, >tm1, >tm2, >tm3, >tm4, >tm5, >tm6, >tm7, >tm8, >tm9, >tm10, >tm11
tm0:  !scr "january", 0
tm1:  !scr "february", 0
tm2:  !scr "march", 0
tm3:  !scr "april", 0
tm4:  !scr "may", 0
tm5:  !scr "june", 0
tm6:  !scr "july", 0
tm7:  !scr "august", 0
tm8:  !scr "september", 0
tm9:  !scr "october", 0
tm10: !scr "november", 0
tm11: !scr "december", 0

tx_mon1_lo: !byte <ts0, <ts1, <ts2, <ts3, <ts4, <ts5, <ts6, <ts7, <ts8, <ts9, <ts10, <ts11
tx_mon1_hi: !byte >ts0, >ts1, >ts2, >ts3, >ts4, >ts5, >ts6, >ts7, >ts8, >ts9, >ts10, >ts11
ts0:  !scr "jan", 0
ts1:  !scr "feb", 0
ts2:  !scr "mar", 0
ts3:  !scr "apr", 0
ts4:  !scr "may", 0
ts5:  !scr "jun", 0
ts6:  !scr "jul", 0
ts7:  !scr "aug", 0
ts8:  !scr "sep", 0
ts9:  !scr "oct", 0
ts10: !scr "nov", 0
ts11: !scr "dec", 0

tx_alexline_lo: !byte <ta0, <ta1
tx_alexline_hi: !byte >ta0, >ta1
ta0: !scr "alex: ", $22, "nice to have you at dinner.", $22, 0
ta1: !scr "alex: ", $22, "the garage smells of solder.", $22, 0

tx_lililine_lo: !byte <tl0, <tl1, <tl2, <tl3
tx_lililine_hi: !byte >tl0, >tl1, >tl2, >tl3
tl0: !scr "lili asks what a sid chip is.", 0
tl1: !scr "lili wants to help at your stand.", 0
tl2: !scr "lili calls the garage ", $22, "our shop", $22, ".", 0
tl3: !scr "lili says old computers are boring.", 0

tx_lilimkt_lo: !byte <tk0, <tk1, <tk2, <tk3
tx_lilimkt_hi: !byte >tk0, >tk1, >tk2, >tk3
tk0: !scr "lili: curious.", 0
tk1: !scr "lili helps at the stand. +20%", 0
tk2: !scr "lili is your partner. +20%", 0
tk3: !scr "lili stays home. bored.", 0

tx_lenhint_lo: !byte <th0, <th1, <th2
tx_lenhint_hi: !byte >th0, >th1, >th2
th0: !scr "about 60 decisions, 10 min ", 0
th1: !scr "about 80 decisions, 20 min ", 0
th2: !scr "about 100 decisions, 30 min", 0

tx_jobnote_lo: !byte <tj0, <tj1, <tj2, <tj3
tx_jobnote_hi: !byte >tj0, >tj1, >tj2, >tj3
tj0: !scr "safe", 0
tj1: !scr "risk", 0
tj2: !scr "sun", 0
tj3: !scr "+2", 0

tx_solder_lo: !byte <tq0, <tq1, <tq2, <tq3
tx_solder_hi: !byte >tq0, >tq1, >tq2, >tq3
tq0: !scr "smoke. it will come back worse.", 0
tq1: !scr "it holds. no better, no worse.", 0
tq2: !scr "clean joints. a step better.", 0
tq3: !scr "perfect. like from the factory.", 0

tx_epil_lo: !byte <te0, <te1, <te2, <te3
tx_epil_hi: !byte >te0, >te1, >te2, >te3
tx_epil2_lo: !byte <tf0, <tf1, <tf2, <tf3
tx_epil2_hi: !byte >tf0, >tf1, >tf2, >tf3
te0: !scr "lili still asks about the old", 0
tf0: !scr "machines. maybe next year.", 0
te1: !scr "lili helped at your stand. she", 0
tf1: !scr "wants her own c64 for her birthday.", 0
te2: !scr "lili runs the stand better than", 0
tf2: !scr "you. she calls it: still loading.", 0
te3: !scr "lili spent the year with friends.", 0
tf3: !scr "the garage was always closed to her.", 0

tx_epia_lo: !byte <tg0, <tg1
tx_epia_hi: !byte >tg0, >tg1
tx_epia2_lo: !byte <tn0, <tn1
tx_epia2_hi: !byte >tn0, >tn1
tg0: !scr "alex says the garage is too small.", 0
tn0: !scr "but says it smiling.", 0
tg1: !scr "alex has stopped asking when", 0
tn1: !scr "you'll be home. that is the worst.", 0

; ---- the story: lines, $ff ends ----
story_text:
    !scr "it is 2027. the machines of 1982", 0
    !scr "are worth more than ever, and you", 0
    !scr "want them all.", 0
    !byte 0
    !scr "the hobby costs money. so you make", 0
    !scr "it pay: you bid on bidbox, haggle", 0
    !scr "at flea markets at dawn, recap old", 0
    !scr "boards, trade on the phone and show", 0
    !scr "your finds at the retro expos.", 0
    !byte 0
    !scr "every year has its grails. a golden", 0
    !scr "c64, a prototype nobody has seen.", 0
    !scr "find them before new year's eve.", 0
    !byte 0
    !scr "but there is alex, and there is", 0
    !scr "lili. a school play does not wait", 0
    !scr "for an auction to close.", 0
    !byte 0
    !scr "the calendar jumps from event to", 0
    !scr "event. take your time. choose well.", 0
    !byte $ff

credits_text:
    !scr "still loading", 0
    !byte 0
    !scr "a teletype games production", 0
    !byte 0
    !scr "code, graphics, text and design", 0
    !scr "made with ai.", 0
    !byte 0
    !scr "the teletype games splash and the", 0
    !scr "common routines: acmelib.", 0
    !scr "assembled with acme. graphics drawn", 0
    !scr "in warpengine paint.", 0
    !byte 0
    !scr "product names belong to their owners.", 0
    !scr "the people and the news are made up.", 0
    !byte $ff

; ---- help.asm: tips, grandpa Karl, the small goals, the price marks ----
txt_tip0: !scr "family day soon: keep it free", 0
txt_tip1: !scr "a machine needs work: the bench", 0
txt_tip2: !scr "expo soon: book a booth (poster)", 0
txt_tip3: !scr "flea market soon: book a stand (car)", 0
txt_tip4: !scr "a good machine: sell it (pc)", 0
txt_tip5: !scr "little to sell: bid on bidbox (pc)", 0
txt_tip_goal: !scr "goal: ", 0
txt_tip_next: !scr "n jumps to the next event", 0
txt_t_karl: !scr "phone", 0
txt_karl_calls: !scr "grandpa karl calls:", 0
txt_karl0: !scr "", $22, "kid! welcome to the hobby.", $ff
           !scr "the joystick walks the garage, fire", $ff
           !scr "opens a spot, n skips to the next", $ff
           !scr "event. buy low, fix it, sell dear.", $ff
           !scr "and the tip at the bottom helps.", $22, 0
txt_karl1: !scr "", $22, "that one on your shelf needs work.", $ff
           !scr "take it to the bench: a clean tests", $ff
           !scr "it, a recap lifts the condition.", $ff
           !scr "a fixed machine sells for more.", $22, 0
txt_karl2: !scr "", $22, "now that's a nice machine! list it", $ff
           !scr "on bidbox with a reserve, or book a", $ff
           !scr "stand at the next flea market. the", $ff
           !scr "hot category pays the most.", $22, 0
txt_karl3: !scr "", $22, "alex and lili have plans this week.", $ff
           !scr "the machines will wait, the kids", $ff
           !scr "won't. miss too much, and alex says", $ff
           !scr "no to the big buys.", $22, 0
txt_karl4: !scr "", $22, "the expo is coming! put up to six", $ff
           !scr "machines on the table: a computer,", $ff
           !scr "a drive and a monitor draw a crowd.", $ff
           !scr "it makes your name, too.", $22, 0
txt_t_goals: !scr "small goals", 0
txt_gl_head: !scr "a goal reached: reputation +1", 0
txt_gl_new:  !scr "[*] ", 0
txt_gl_done: !scr "[x] ", 0
txt_gl_open: !scr "[ ] ", 0
txt_gl_note: !scr "each one, the first time this year,", $ff
             !scr "is worth a point of reputation.", 0
txt_goal0: !scr "sell an item on bidbox", 0
txt_goal1: !scr "finish a bench job", 0
txt_goal2: !scr "run a stand at a flea market", 0
txt_goal3: !scr "show at an expo", 0
txt_goal4: !scr "make a deal with a collector", 0
txt_vd_good: !scr "a good buy", 0
txt_vd_fair: !scr "fair", 0
txt_vd_dear: !scr "too dear", 0
txt_ask_legend: !scr "green: a good buy  red: too dear", 0
