local H = dofile("tests/helpers.lua")

local AspectSelection = H.load("game/scripts/AspectSelection.lua")
local weapons = { "SwordWeapon", "BowWeapon" }

-- off / bad config / bad input
assert(AspectSelection.GetWeapon(nil, 2, weapons) == nil, "nil config returns nil")
assert(AspectSelection.GetWeapon({ Enabled = false, Player2Weapon = "BowWeapon" }, 2, weapons) == nil, "disabled returns nil")
assert(AspectSelection.GetWeapon({ Enabled = true, Player2Weapon = "" }, 2, weapons) == nil, "empty weapon returns nil")
assert(AspectSelection.GetWeapon({ Enabled = true, Player2Weapon = "SpearWeapon" }, 2, weapons) == nil, "unlisted weapon returns nil")

-- player 1 never gets a custom weapon
assert(AspectSelection.GetWeapon({ Enabled = true, Player2Weapon = "BowWeapon" }, 1, weapons) == nil, "player1 nil")

-- player 2 gets the configured weapon
assert(AspectSelection.GetWeapon({ Enabled = true, Player2Weapon = "BowWeapon" }, 2, weapons) == "BowWeapon", "player2 weapon")

-- aspect variant
assert(AspectSelection.GetAspect(nil, 2) == 1, "nil config aspect 1")
assert(AspectSelection.GetAspect({ Enabled = true, Player2Aspect = 3 }, 2) == 3, "aspect 3")
assert(AspectSelection.GetAspect({ Enabled = true, Player2Aspect = 0 }, 2) == 1, "aspect 0 clamps to 1")
assert(AspectSelection.GetAspect({ Enabled = true, Player2Aspect = 2 }, 1) == 1, "player1 aspect 1")
assert(AspectSelection.GetAspect({ Enabled = true, Player2Aspect = 99 }, 2) == 4, "aspect caps at 4")

print("PASS aspect selection")