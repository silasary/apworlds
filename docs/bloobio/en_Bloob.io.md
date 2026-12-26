# Bloob.io

## What is randomized?

Bloob.io is a collection of casual games played in the browser. Your world starts with almost
nothing, and the rest is spread across the multiworld as items.

### Yacht

- **Items:** every scoring category except the ones you start with (Chance, plus a few at random), and
  each extra roll per turn up to the usual three.
- **Checks:** reaching a score for the first time in a single game, up to your target score. The
  first few come quickly; the last ones each take a better game.
- **Goal:** reach the target score in one game.

A category you have not received is locked for the game: you cannot score it, and the game ends once
the categories you have are filled.

### Solitaire

- **Items:** a key for each suit's foundation except the one you start with (every other foundation
  is padlocked, and no card goes up it), Draw One (you start turning three at a time), two Extra
  Passes (one pass through the deck, then three, then as many as you like), and three Undo and three
  Hint tokens.
- **Checks:** each suit's cards from the ace up to a rank (seven by default) reaching their
  foundation, in any deal, and clearing a deal.
- **Goal:** clear a deal, which takes every key.

How far up a foundation the logic expects you to get grows with every key you hold, Draw One and
each Extra Pass: on Medium, one key alone is up to the three, one key and Draw One up to the five,
two keys up to the four, and two keys with both passes up to the six.

### Spot the Difference

- **Items:** each scene in your world except the one you start with, and four Antennas. The
  picture is cut into six panels and four of them start off the air, as TV static, where a click
  finds nothing (and costs nothing). Each Antenna tunes in one more.
- **Checks:** in each scene, the first difference found in a round, four found in one round, and a
  Clean Sweep: every difference in a round, with every panel tuned in.
- **Goal:** Clean Sweeps in two scenes (by default).

### Wordrace

- **Items:** each vowel except the ones you start with (A, plus one more at random by default), the
  consonants N, R, S and T except the two you start with, and Field Sections. The field is cut into
  six sections and four of them start open (by default); each Field Section opens one more, in an
  order your seed picks.
- **Checks:** reaching a score in a single round, every 150 points up to your target score, and
  finding a word of four, five, six and seven letters in a round.
- **Goal:** reach the target score (1200 by default) in one round.

### Difficulty

`difficulty` (easy, medium or hard; medium by default) sets how good a player the logic counts on.
Easy expects a little less than an ordinary player scores, and one card less up each Solitaire
foundation. Hard expects a quarter more in Yacht, twice the median in Wordrace and two cards more up
each foundation, and lets the target scores go higher: up to 200 in Yacht and 4200 in Wordrace.
Spot the Difference is the same at every difficulty.

The world's goal is every game you switched on complete. Items received during a game count at once,
in the game under way.

## Where do I play?

On [bloob.io/archipelago](https://bloob.io/archipelago). See the setup guide.