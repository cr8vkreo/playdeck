# Adding fighters

The roster grows by itself. There are two ways in, and nothing else in the
game has to change: the select page, random picks, portraits, Last Bell, the
entrance and online play all read the same list.

**For everybody.** Add a row at the end of `fighters.json` and ship the next
build. `no` is the fighter's own number: take the next free one and never
change or reuse it, saves remember it. `name` is up to ten letters.

`look` is written with the words of the fighter editor (`OPTIONS` in
`wardrobe.gd`), for example `"HAIR":"BOX BRAIDS"`. Skin, hair and eye colours
and the home arena take the number the editor shows. Whatever is left out is
that of a plain starter. Power, speed, chin and stamina come from the
`FIGHT PLAN`, so a new fighter is never simply better than the others.

`full`, `home`, `style`, `bio`, `words` (said after a win), `facts` and
`record` (wins, losses, knockouts) are optional.

`edge` is what only they can do: one of the names in `edges.gd`, for example
`"edge":"LONG MEMORY"`. Without it they get the one of their `FIGHT PLAN`. A new
edge is a row in `LIST` there, what it does in `step`, `swing` or `landed`, and
a test in `check_edges.gd`. Always write down how to beat it.

`bash tests/ringside.sh check_roster` names every row it cannot read.

**On one device.** The player makes them: MAKE A FIGHTER in the menu, or
Triangle / Y on the select page. Up to 300, kept in the player's own save.
Somebody they meet online sees them as they are.
