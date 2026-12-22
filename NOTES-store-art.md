# Store art: where this stopped

The App Store search creative (3840x2560) for this app is not made yet. Nothing
was changed in this repo.

## Next step

1. Get the app's screens. There are captures in `store/` and a harness in
   `test/`; check what shape they are in and whether they run off the original
   machine before building anything on them.
2. Build one panel per locale at
   `fastlane/screenshots/<locale>/designed/search-3840x2560.png`: the app's
   name line, its promise as the headline, a short feature line, and three
   phones with the middle one raised.
3. Use the app's own screens only: no paywall, no price, no free-tier screen,
   Latin digits only, nothing clipped or covered.
4. Look at every panel before pushing it, and open the top corner of each new
   capture to check for a debug banner.

The shape to copy is the quitvaping set (branch `art/search-3840x2560`,
`fastlane/screenshots/<locale>/designed/`).

## The numbers on the stats screen

The search-results frame shows "52/588 answered" and seven category percentages.
A reader who multiplies a percentage by a room's question count gets one more
than 52 and concludes the screen is broken. It is not: 52 counts distinct
questions answered (50 seeded attempts plus the two the capture answers), while
each category figure is accuracy - correct over attempted - not coverage of the
room. 7 of 9 is 78, 6 of 7 is 86, 7 of 8 is 88, 6 of 8 is 75.
