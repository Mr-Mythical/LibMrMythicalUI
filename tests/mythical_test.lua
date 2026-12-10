-- Run from the repository root: lua tests/mythical_test.lua
-- Checks the character keys and site links in Mythical.lua without the game.
-- The expected keys are the site's squash() of the same realms and names.

local region = 3
function GetCurrentRegion()
	return region
end
function GetNormalizedRealmName()
	return "TarrenMill"
end

strmatch = string.match
dofile("LibStub/LibStub.lua")
assert(loadfile("Core.lua"))("LibMrMythicalUI")
dofile("Mythical.lua")
local lib = LibStub("LibMrMythicalUI-1.0")

local failures = 0
local function eq(actual, expected, what)
	if actual ~= expected then
		failures = failures + 1
		print(("FAIL %s: expected %s, got %s"):format(what, tostring(expected), tostring(actual)))
	end
end

-- Region ids
eq(lib:RegionSlug(1), "us", "region 1")
eq(lib:RegionSlug(2), "kr", "region 2")
eq(lib:RegionSlug(3), "eu", "region 3")
eq(lib:RegionSlug(4), "tw", "region 4")
eq(lib:RegionSlug(5), nil, "region 5 (China) is not covered")
eq(lib:RegionSlug(), "eu", "current region")

-- Realm keys: in-game names, display names and site slugs agree.
local realms = {
	{ "TarrenMill", "tarrenmill" },
	{ "Tarren Mill", "tarrenmill" },
	{ "tarren-mill", "tarrenmill" },
	{ "Kel'Thuzad", "kelthuzad" },
	{ "AzjolNerub", "azjolnerub" },
	{ "Azjol-Nerub", "azjolnerub" },
	{ "AggraPortuguês", "aggraportugues" },
	{ "Aggra (Português)", "aggraportugues" },
	{ "aggra-português", "aggraportugues" },
	{ "LaCroisadeécarlate", "lacroisadeecarlate" },
	{ "la-croisade-écarlate", "lacroisadeecarlate" },
	{ "ConfrérieduThorium", "confrerieduthorium" },
	{ "Area52", "area52" },
	{ "Гордунни", "гордунни" },
}
for _, case in ipairs(realms) do
	eq(lib:RealmKey(case[1]), case[2], "realm " .. case[1])
end

-- Names: lowercase with accents kept.
eq(lib:NameKey("Braunerr"), "braunerr", "ascii name")
eq(lib:NameKey("Ëlfquèen"), "ëlfquèen", "latin-1 name keeps accents")
eq(lib:NameKey("ÀÉÎÕÜÇÑ"), "àéîõüçñ", "latin-1 capitals")
eq(lib:NameKey("Ёжик"), "ёжик", "cyrillic name")
eq(lib:NameKey("ПРИВЕТ"), "привет", "cyrillic capitals")

-- Full names and keys
local n, r = lib:SplitFullName("Braunerr-TarrenMill")
eq(n, "Braunerr", "split name")
eq(r, "TarrenMill", "split realm")
n, r = lib:SplitFullName("Braunerr")
eq(n, "Braunerr", "name without realm")
eq(r, nil, "no realm")
eq(lib:CharacterKey("Braunerr"), "eu:tarrenmill:braunerr", "key on own realm")
eq(lib:CharacterKey("Ëlf", "AggraPortuguês", "eu"), "eu:aggraportugues:ëlf", "key elsewhere")
eq(lib:CharacterKey("Someone", "Stormrage", nil), "eu:stormrage:someone", "region defaults")
eq(lib:CharacterKey("", "Stormrage", "us"), nil, "no name")

-- Links
eq(lib:CharacterURL("Braunerr"), "https://mrmythical.com/character/eu/tarrenmill/braunerr?src=addon", "own link")
eq(
	lib:CharacterURL("Ëlf", "AggraPortuguês"),
	"https://mrmythical.com/character/eu/aggraportugues/%C3%ABlf?src=addon",
	"encoded link"
)
eq(
	lib:CharacterURL("Braunerr", nil, nil, "grinder"),
	"https://mrmythical.com/character/eu/tarrenmill/braunerr?src=grinder",
	"link that names its addon"
)
region = 5
eq(lib:CharacterURL("Someone"), nil, "no link outside covered regions")
region = 3
eq(
	lib:GradientURL({ 2900.4, 3250, 0, -5, 1499.6 }),
	"https://mrmythical.com/gradient?scores=3250,2900,1500&src=addon",
	"gradient link"
)
eq(
	lib:GradientURL({ 3250 }, "Grinder"),
	"https://mrmythical.com/gradient?scores=3250&src=grinder",
	"gradient link that names its addon"
)
eq(lib:SiteURL(), "https://mrmythical.com/?src=addon", "front page link")
eq(lib:SiteURL("/addons"), "https://mrmythical.com/addons?src=addon", "page link")
eq(lib:SiteURL("/addons", "a b&c=d"), "https://mrmythical.com/addons?src=abcd", "source keeps letters, digits and dashes")
eq(lib:SiteURL("/addons", 7), "https://mrmythical.com/addons?src=addon", "source that is no text")
eq(lib.Links.SUPPORT, nil, "no support link in game")
eq(lib.SupporterBadgeText, nil, "no supporter badge in game")
local many = {}
for i = 1, 40 do
	many[i] = i * 10
end
local _, commas = lib:GradientURL(many):gsub(",", "")
eq(commas, 29, "gradient link keeps 30 scores")
eq(lib:UrlEncode("a b/ä"), "a%20b%2F%C3%A4", "url encode")

if failures > 0 then
	print(failures .. " failed")
	os.exit(1)
end
print("mythical_test: all passed")
