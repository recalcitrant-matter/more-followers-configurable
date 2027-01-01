# More Followers - Configurable

Ten followers instead of five for [Battle Brothers](https://store.steampowered.com/app/365360/Battle_Brothers/), no Legends needed.

![Ten followers around the campfire](screenshots/campfire.webp)

I was looking for a mod that adds more followers and at first only found one for Legends. So I rebuilt it for the base game with the help of AI, and it grew from there. By now most of it can be changed in the options, and you can uninstall it without losing your save.

## What it does

There are ten seats at the campfire. They unlock with renown, the last one at 8,000. From the 6th follower on, each one costs 5% more.

Right-click a follower to fire them. You don't get any money back by default, but you can turn on refunds, for replacing someone too:

![The hire window with the price and the refund](screenshots/hire.webp)

(With the price increase cranked up to 50%. It's not that expensive by default.)

These are the options, all in MSU's mod settings:

| Option | Default |
|---|---|
| Renown for each seat | 250, 500, 750, 1400, 1800, 2250, 2750, 3350, 4000, 8000 |
| Price increase per follower | 5% |
| Increase starts with | 6th follower |
| Refund | 0% |
| Ignore hiring requirements | off |

## Installing

You need the Blazing Deserts DLC, [Modern Hooks](https://www.nexusmods.com/battlebrothers/mods/685) and [MSU](https://www.nexusmods.com/battlebrothers/mods/479) (1.9.0 or newer). Install the zip with Vortex, or drop it into the game's `data` folder without unpacking it. Running campaigns are fine.

## Uninstalling

Just remove it, your save will still load. You keep the followers in seats 1-5, the other five are gone. If you put the mod back later, they come back too, even if you kept playing without it.

This works because the extra followers are stored in `World.Flags`, not in the retinue itself, which only has room for five. Still, make a backup. It's a mod.

## Other mods

[Retinue Promotions](https://www.nexusmods.com/battlebrothers/mods/681) works. The refund includes what you paid for a promotion.

Mods that add seats themselves or replace the follower system don't work together with this one. The game will warn you about Legends (it already has ten seats anyway), More Followers - Legends, More Retinue Member Slots, Expanded Retinue, Retinue Overhaul and Cart Expansion, Pandora's Hobby and Reforged Retinue.

If you're coming from a mod with more than ten seats, dismiss everyone from seat 11 up before you switch. Otherwise the save won't load.

## Things to know

- Followers you replace while the mod is uninstalled can show up again once you put it back.
- After uninstalling, the game might not tell you about new seats in that campaign anymore. You still get them.
- Followers from other mods disappear if you remove their mod. In seats 6-10 they also lose any extra data they save.

Found a bug? Open an issue and attach your `log.html` from `Documents\Battle Brothers`.

## Building it yourself

`npm run build` makes the zip, you'll find it in `dist`. Needs Node.js 22.2 or newer.

## Credits

The idea and the default renown values are from [More Retinue Member Slots](https://www.nexusmods.com/battlebrothers/mods/281) by Flash2, who was fine with me publishing this. Thanks! I started out from [More followers - Legends](https://www.nexusmods.com/battlebrothers/mods/952) by 2225096098. And none of this would work without Modern Hooks and MSU.

The code was written by AI (Claude by Anthropic). I decided what it should do, read and reviewed the code, and tested the mod in the game.

## License

[MIT](LICENSE) for the code. The artwork in the screenshots belongs to Overhype Studios. This is a fan project, they have nothing to do with it.
