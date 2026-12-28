# PGA TOUR 2K23

Play local stroke play against simulated rivals in an independent season. Use a substitute course and manual
entry if needed. Windows profile reading is optional.

These are simplified house rules. Each event gives one check per hole the first time it is played, regardless of
score. Additional rounds and subsequent seasons count toward results only. The first event is open. Each
Progressive Tour Pass grants the next event in order. Passes persist through seasons. Souvenir Golf Balls are
filler. The generator assumes repeat attempts can succeed and requires access to every event. The companion
verifies actual results.

**Complete both** requires the Cup and all four major titles in the same multiworld. Wins persist across
seasons. Winning the Cup first leaves only the missing majors. Winning all majors first leaves the Cup schedule
active. The medium nine-hole schedule has 81 unique checks and eight passes. Extra attempts never duplicate
checks.

**FedEx Cup** starts with you and 11 simulated golfers. Short, medium and full seasons have four, six and eight
regular events respectively, including four majors. First through twelfth earn 500, 300, 190, 135, 110, 100, 90,
85, 80, 75, 70 and 65 points. The top eight advance to FedEx St. Jude. The top five then reach the BMW
Championship. The top three qualify for the TOUR Championship at East Lake. Playoff events award triple points.
The three finalists receive a two, one or zero stroke advantage in points order. Lowest adjusted total wins the
Cup. Missing a cut or losing the finale starts a new season with fresh points. Ties favor the player, then
roster order. Standings show the active field.

**Career Grand Slam** requires a win at the Masters, PGA Championship, U.S. Open and The Open. Wins carry over.
Each new season schedules only the missing titles. No playoff or Cup win is required.

Opponent results are seeded by slot, season and event. Each three holes contributes -1, 0 or +1 with weights 1,
3 and 1. Easy adds one rival stroke per three holes and hard subtracts one. All rounds count toward the
tournament result. Suggested venues are substitutes for the custom schedule.

**Playoff Checks** decides what the FedEx Cup playoff holes may hold. FedEx St. Jude, the BMW Championship and
the TOUR Championship only open after you make each cut, which the generator cannot predict. With the default
filler_only, those holes only receive filler, so other players never wait on your standings. any_item allows
anything there. Career Grand Slam has no playoffs.

**Scoring is on your honor.** Manual entries are not verified against the game. The optional profile reader
checks that the scorecard matches the scheduled course and your earlier holes.

## YAML

- goal = complete_both, win_fedex_cup or career_grand_slam. Pick one before generation.
- season_length = short, medium or full. Ignored for the Slam.
- holes_per_round = front_nine or full_round. Numbers 9 and 18 also work.
- rounds_per_tournament = 1 through 4.
- opponent_difficulty = easy, normal or hard.
- playoff_checks = filler_only or any_item. Ignored for the Slam.

The combined medium schedule with two full rounds has 162 checks and eight passes. The second round affects standings only.