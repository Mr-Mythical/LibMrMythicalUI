# Site links and character keys (`Mythical.lua`)

What every Mr. Mythical addon shares about mrmythical.com. Added in MINOR 11; links carry a source tag since MINOR 12. MINOR 13 takes the support link out of the panel.

An addon cannot open a browser or go online, so links are shown in a copy
dialog, and site data reaches the addons as data files the leaderboard server
writes at release (see the addon data contract in the Leaderboard-server README).

## Character keys

`lib:CharacterKey(name, realm, region)` returns `region:realm:name`, the key the
site, the leaderboard server and every addon use to match a character:

- `region`: `us`, `eu`, `kr` or `tw` (`lib:RegionSlug()`; China is not covered).
- `realm`: `lib:RealmKey(realm)`, accents dropped, lowercase, letters and digits only.
  `TarrenMill`, `Tarren Mill` and `tarren-mill` all give `tarrenmill`, like the site's `squash`.
- `name`: `lib:NameKey(name)`, lowercase with accents kept.

`realm` defaults to your own realm and `region` to the current one. Lowercasing
covers ASCII, Latin-1 and Cyrillic (`lib:Utf8Lower`). Korean, Taiwanese and
Russian clients name realms in their own script, which does not match the
site's English realm names.

`lib:SplitFullName("Name-Realm")` splits a unit's full name.

## Links

| Call | Gives |
| --- | --- |
| `lib.Links.SITE`, `.DISCORD` | mrmythical.com, the Discord invite |
| `lib:SiteURL(path, source)` | A site address tagged with where it came from: `https://mrmythical.com/addons?src=addon` |
| `lib:CharacterURL(name, realm, region, source)` | The character's page; nil outside the covered regions |
| `lib:GradientURL(scores, source)` | Gradient Grinder with these scores (whole, highest first, at most 30) |
| `lib:UrlEncode(text)` | Percent-encoded UTF-8 |

The character link carries the realm key; the site finds the realm and
redirects to the page's own address.

Every link ends in a source tag, `?src=addon`, so the site can count the
visits that addon links bring. An addon that wants its own count passes its
name as `source` (Gradient Grinder passes `"grinder"`); the site counts only
the sources it knows and takes the tag out of the address bar.

## UI

- `lib:ShowCopyDialog(title, text, hint)`: one dialog for all addons, text
  selected for Ctrl+C. It closes on Escape, Enter, Done, or a moment after Ctrl+C.
- `lib:CreateLinksPanel(parent, { width, intro })`: the site and Discord
  with a Copy link button each. Place it with `SetPoint`; it sizes itself.
  It carries no support or Patreon link, and `intro` must not ask for
  support either: Blizzard's addon policy allows no donation requests or
  advertisements in game.
- `lib:SupporterBadgeText()`: `|T…|t Mr. Mythical supporter` for a tooltip line.

## Tests

```
lua tests/mythical_test.lua
```

Runs the key and link rules outside the game (Lua 5.1 or later).
