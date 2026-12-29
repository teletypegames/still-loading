; -----------------------------------------------------------
; rules.asm - pulls in the rules of a year: the same steps, in
; the same order, as tools/sl/sim. The random numbers are drawn
; exactly where the Go draws them, so a seed gives the same year
; on both (make selftest checks it). No screen in here: this is
; all that the self-test needs
; -----------------------------------------------------------
!src "core/base/text.asm"
!src "core/base/math.asm"
!src "core/shelf/rules.asm"
!src "core/garage/rules.asm"
!src "core/calendar/rules.asm"
!src "core/calendar/advance.asm"
!src "core/family/rules.asm"
!src "core/work/rules.asm"
!src "core/news/rules.asm"
!src "core/market/rules.asm"
!src "core/expo/rules.asm"
!src "core/bidbox/rules.asm"
!src "core/bench/rules.asm"
!src "core/phone/rules.asm"
!src "core/year/new_year.asm"
!src "core/year/rules.asm"
!src "core/test/bot.asm"
!src "core/test/years.asm"
