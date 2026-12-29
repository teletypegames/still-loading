; -----------------------------------------------------------
; rules.asm - pulls in the rules of a year: the same steps, in
; the same order, as tools/sl/sim. The random numbers are drawn
; exactly where the Go draws them, so a seed gives the same year
; on both (make selftest checks it). No screen in here: this is
; all that the self-test needs
; -----------------------------------------------------------
!src "lib/still-loading-core/core/base/text.asm"
!src "lib/still-loading-core/core/base/math.asm"
!src "lib/still-loading-core/core/shelf/rules.asm"
!src "lib/still-loading-core/core/garage/rules.asm"
!src "lib/still-loading-core/core/calendar/rules.asm"
!src "lib/still-loading-core/core/calendar/advance.asm"
!src "lib/still-loading-core/core/family/rules.asm"
!src "lib/still-loading-core/core/work/rules.asm"
!src "lib/still-loading-core/core/news/rules.asm"
!src "lib/still-loading-core/core/market/rules.asm"
!src "lib/still-loading-core/core/expo/rules.asm"
!src "lib/still-loading-core/core/bidbox/rules.asm"
!src "lib/still-loading-core/core/bench/rules.asm"
!src "lib/still-loading-core/core/phone/rules.asm"
!src "lib/still-loading-core/core/year/new_year.asm"
!src "lib/still-loading-core/core/year/rules.asm"
!src "lib/still-loading-core/core/test/bot.asm"
!src "lib/still-loading-core/core/test/years.asm"
