// More Followers for the base game: 10 retinue slots, right-click a follower to dismiss them.
// The idea comes from "More Retinue Member Slots" by Flash2 (https://www.nexusmods.com/battlebrothers/mods/281).
// Development started from "More followers - Legends" by 2225096098 (https://www.nexusmods.com/battlebrothers/mods/952).
// Rewritten mostly with Claude (Anthropic).
::MoreFollowers <- {
	ID = "mod_more_followers_configurable",
	Version = "1.0.0",
	Name = "More Followers - Configurable",
	FlagPrefix = "MoreFollowers.Slot",
	// The base game always loads into exactly this many slots.
	VanillaSlots = 5,
	// Defaults, one entry per slot: index into Const.BusinessReputation (the renown needed to unlock it).
	SlotRequirements = [4, 5, 6, 8, 9, 10, 11, 12, 13, 14],
	// "Unknown", the renown of a new company. The levels below it make no sense for a slot.
	LowestRequirement = 3,

	function addSettings()
	{
		local values = [];
		local labels = [];

		for (local i = this.LowestRequirement; i < ::Const.BusinessReputation.len(); ++i)
		{
			values.push(i);
			labels.push(::Const.Strings.BusinessReputation[i] + " (" + ::Const.BusinessReputation[i] + ")");
		}

		local page = this.Mod.ModSettings.addPage("General");
		page.addTitle("RenownTitle", "Renown needed for each follower seat");

		foreach (i, requirement in this.SlotRequirements)
		{
			local setting = page.addSliderSetting("Seat" + i, requirement, values, labels, "Seat " + (i + 1), "Renown your company needs to unlock this seat.\n\nSeats always unlock from the lowest to the highest renown, whatever their order here. Followers you already hired stay.");
			setting.addAfterChangeCallback(@(_oldValue) ::MoreFollowers.updateSlotRequirements());
			// MSU puts two sliders in a row, which cuts off the labels. The size is that of a slider.
			page.addSpacer("SeatSpacer" + i, "35rem", "8rem");
		}

		page.addTitle("HiringTitle", "Hiring and firing");
		page.addRangeSetting("PriceIncrease", 5, 0, 100, 5, "Price increase per follower (%)", "Makes each further follower more expensive, from the one set in 'Increase starts with follower'. If that is the 6th, a value of 20 makes the 6th cost 20% more, the 7th 40% more, up to 100% more for the 10th. Replacing a follower costs as much as hiring the last one did.\n\nAt 0, prices never change, as in the base game.");
		page.addRangeSetting("PriceIncreaseStart", this.VanillaSlots + 1, 2, this.SlotRequirements.len(), 1, "Increase starts with follower", "The first follower who costs more. Does nothing while the price increase is 0.");
		page.addRangeSetting("DismissRefund", 0, 0, 100, 5, "Refund when firing (%)", "How much of the normal price you get back when you fire or replace a follower. Price increases are not refunded.\n\nWhen you replace someone, you need the full price of the new follower first.");
		page.addBooleanSetting("IgnoreRequirements", false, "Ignore hiring requirements", "Hire any follower without meeting their requirements first. They are still listed. Seats still need their renown, and followers still cost crowns.");
	}

	function getOption( _id )
	{
		return this.Mod.ModSettings.getSetting(_id).getValue();
	}

	function updateSlotRequirements()
	{
		local requirements = [];

		foreach (i, _ in this.SlotRequirements)
		{
			requirements.push(this.getOption("Seat" + i).tointeger());
		}

		// The base game counts how many entries are reached, and shows entry i on the locked seat i.
		requirements.sort();
		::Const.FollowerSlotRequirements = requirements;
	}
};

::MoreFollowers.HooksMod <- ::Hooks.register(::MoreFollowers.ID, ::MoreFollowers.Version, ::MoreFollowers.Name);
::MoreFollowers.HooksMod.require("mod_msu >= 1.9.0");
::MoreFollowers.HooksMod.conflictWith(
	"mod_legends (Legends) [Legends has its own retinue code, this mod is for the base game only]",
	"mod_more_followers_fixed (More Followers - Legends) [remove the old version]",
	"mod_more_followers (More Retinue Member Slots) [does the same as this mod, use only one of them]",
	"tnf_expandedRetinue (Expanded Retinue) [changes the follower seats too]",
	"mod_majin_rce (Retinue Overhaul and Cart Expansion) [changes the follower seats too]",
	"mod_pandoras_hobby (Pandora's Hobby) [has its own follower system with 5 seats]",
	"mod_reforged_retinue (Reforged Retinue) [has its own follower system with 5 seats]"
);

::MoreFollowers.HooksMod.queue(">mod_msu", function()
{
	::MoreFollowers.Mod <- ::MSU.Class.Mod(::MoreFollowers.ID, ::MoreFollowers.Version, ::MoreFollowers.Name);
	::MoreFollowers.addSettings();
	::MoreFollowers.updateSlotRequirements();

	::Hooks.registerCSS("ui/mods/mod_more_followers_configurable.css");
	::Hooks.registerLateJS("ui/mods/mod_more_followers_configurable.js");

	::MoreFollowers.HooksMod.hook("scripts/retinue/retinue_manager", function(q)
	{
		// The seat a follower is being hired for, set when its hire dialog opens.
		q.m.MoreFollowers_HireSlot <- null;

		q.create = @(__original) function()
		{
			__original();

			// The base game creates no slots at all without the Blazing Deserts DLC.
			if (this.m.Slots.len() != 0)
			{
				this.m.Slots.resize(::MoreFollowers.SlotRequirements.len());
			}
		}

		q.clear = @(__original) function()
		{
			__original();
			this.m.Slots.resize(::MoreFollowers.SlotRequirements.len());
		}

		// Save format: the base game crashes while loading a save with a follower beyond slot 5.
		// So the retinue itself is written exactly like the base game would, and the extra slots are
		// kept in World.Flags. Without this mod, saves still load and carry the flags along: the extra
		// followers are inactive until the mod is back.
		// Only their IDs are stored. No follower of the base game saves anything else.
		q.onSerialize = @(__original) function( _out )
		{
			if (this.m.Slots.len() <= ::MoreFollowers.VanillaSlots)
			{
				__original(_out);
				return;
			}

			local slots = this.m.Slots;
			this.m.Slots = slots.slice(0, ::MoreFollowers.VanillaSlots);

			try
			{
				__original(_out);
			}
			catch (error)
			{
				this.m.Slots = slots;
				throw error;
			}

			this.m.Slots = slots;
		}

		// __original calls clear() before reading, so saves of the old mod, which have all 10 slots
		// in the retinue data, load as well. They are converted the next time the game is saved.
		q.onDeserialize = @(__original) function( _in )
		{
			__original(_in);

			if (this.MoreFollowers_readFlags())
			{
				::World.Assets.resetToDefaults();
			}

			local extra = 0;

			for (local i = ::MoreFollowers.VanillaSlots; i < this.m.Slots.len(); ++i)
			{
				if (this.m.Slots[i] != null)
				{
					++extra;
				}
			}

			::logInfo("More Followers: loaded with " + extra + " followers in the extra seats");
		}

		q.MoreFollowers_writeFlags <- function()
		{
			for (local i = ::MoreFollowers.VanillaSlots; i < this.m.Slots.len(); ++i)
			{
				local flag = ::MoreFollowers.FlagPrefix + i;

				if (this.m.Slots[i] == null)
				{
					::World.Flags.remove(flag);
				}
				else
				{
					::World.Flags.set(flag, this.m.Slots[i].getID());
				}
			}
		}

		q.MoreFollowers_readFlags <- function()
		{
			local isChanged = false;

			for (local i = ::MoreFollowers.VanillaSlots; i < this.m.Slots.len(); ++i)
			{
				local flag = ::MoreFollowers.FlagPrefix + i;

				if (this.m.Slots[i] != null || !::World.Flags.has(flag))
				{
					continue;
				}

				local id = ::World.Flags.get(flag);
				// getFollower throws on anything but a string, and that would make the save unloadable
				local follower = typeof id == "string" ? this.getFollower(id) : null;

				if (follower == null)
				{
					::logWarning("More Followers: seat " + (i + 1) + " stays empty, its follower '" + id + "' doesn't exist. Was a mod removed?");
				}

				// Already hired if the save was played without this mod in between.
				if (follower != null && !this.hasFollower(id))
				{
					this.m.Slots[i] = follower;
					isChanged = true;
				}
			}

			return isChanged;
		}

		// The base game grants this once every slot is taken, which would now need twice the followers.
		q.setFollower = @(__original) function( _slot, _follower )
		{
			__original(_slot, _follower);

			if (this.getNumberOfCurrentFollowers() >= ::MoreFollowers.VanillaSlots)
			{
				this.updateAchievement("FullHouse", 1, 1);
			}
		}

		q.MoreFollowers_setHireSlot <- function( _slot )
		{
			this.m.MoreFollowers_HireSlot = _slot;
		}

		// A follower who is about to be replaced doesn't count.
		q.MoreFollowers_getPrice <- function( _basePrice )
		{
			local count = 1;

			foreach (i, follower in this.m.Slots)
			{
				if (follower != null && i != this.m.MoreFollowers_HireSlot)
				{
					++count;
				}
			}

			local extra = ::Math.max(0, count + 1 - ::MoreFollowers.getOption("PriceIncreaseStart"));
			return ::Math.round(_basePrice * (1.0 + extra * ::MoreFollowers.getOption("PriceIncrease") * 0.01)).tointeger();
		}

		// For the dismiss popup. The slot images overlap, so it has to say who was clicked.
		q.getCurrentFollowersForUI = @(__original) function()
		{
			local ret = __original();

			foreach (i, follower in this.m.Slots)
			{
				if (follower != null)
				{
					ret[i].Name <- follower.getName();
					ret[i].Refund <- follower.MoreFollowers_getRefund();
				}
			}

			return ret;
		}

		// Like addMoney(), with the same sound, but without raising the company's score. Otherwise it could be
		// raised again and again by dismissing and rehiring.
		q.MoreFollowers_payRefund <- function( _refund )
		{
			if (_refund == 0)
			{
				return;
			}

			local sounds = ::Const.Sound.MoneyTransaction;
			::World.Assets.setMoney(::World.Assets.getMoney() + _refund);
			::Sound.play(sounds[::Math.rand(0, sounds.len() - 1)], ::Const.Sound.Volume.Inventory);
		}

		// Only empties the slot and pays the refund. The follower stays in m.Followers, the list of everyone who can be hired.
		// Returns the slot, or null if the follower isn't hired.
		q.MoreFollowers_dismiss <- function( _followerID )
		{
			foreach (i, follower in this.m.Slots)
			{
				if (follower != null && follower.getID() == _followerID)
				{
					local refund = follower.MoreFollowers_getRefund();
					this.m.Slots[i] = null;
					this.MoreFollowers_payRefund(refund);
					::logInfo("More Followers: fired " + _followerID + " from seat " + (i + 1) + ", refund " + refund);
					::World.Assets.resetToDefaults();
					return i;
				}
			}

			return null;
		}
	});

	::MoreFollowers.HooksMod.hook("scripts/retinue/follower", function(q)
	{
		q.getCost = @(__original) function()
		{
			return ::World.Retinue.MoreFollowers_getPrice(__original());
		}

		// Based on the normal price, so that dismissing and rehiring never makes money.
		q.MoreFollowers_getRefund <- function()
		{
			return ::Math.floor(this.m.Cost * ::MoreFollowers.getOption("DismissRefund") * 0.01).tointeger();
		}

		q.isUnlocked = @(__original) function()
		{
			return ::MoreFollowers.getOption("IgnoreRequirements") || __original();
		}

		// Only shown for hired followers at the campfire.
		q.getTooltip = @(__original) function()
		{
			local ret = __original();
			ret.push({
				id = 2,
				type = "hint",
				icon = "ui/icons/mouse_right_button.png",
				text = "Fire the Follower"
			});
			return ret;
		}
	});

	::MoreFollowers.HooksMod.hook("scripts/ui/screens/world/modules/world_campfire_screen/campfire_hire_dialog_module", function(q)
	{
		q.setCurrentSlot = @(__original) function( _s )
		{
			__original(_s);
			::World.Retinue.MoreFollowers_setHireSlot(_s);
		}

		// For the hire window, so that it can show what replacing the follower pays back.
		q.queryHireInformation = @(__original) function()
		{
			local ret = __original();
			local old = ::World.Retinue.m.Slots[this.m.CurrentSlot];

			if (old != null)
			{
				ret.Refund <- old.MoreFollowers_getRefund();
			}

			return ret;
		}

		// Replacing a follower pays the same refund as dismissing them first.
		q.onHireFollower = @(__original) function( _followerID )
		{
			local retinue = ::World.Retinue;
			local slot = this.m.CurrentSlot;
			local old = retinue.m.Slots[slot];
			// before the change, because it may also end a promotion that is part of the refund
			local refund = old == null ? 0 : old.MoreFollowers_getRefund();
			local ret = __original(_followerID);

			// nobody was replaced if there weren't enough crowns
			if (old != null && !retinue.hasFollower(old.getID()))
			{
				retinue.MoreFollowers_payRefund(refund);
				::World.State.updateTopbarAssets();
				::logInfo("More Followers: replaced " + old.getID() + " in seat " + (slot + 1) + ", refund " + refund);
			}

			return ret;
		}
	});

	::MoreFollowers.HooksMod.hook("scripts/states/world_state", function(q)
	{
		// World.Flags are written before the retinue, so this can't be done in the retinue's own onSerialize.
		q.onSerialize = @(__original) function( _out )
		{
			::World.Retinue.MoreFollowers_writeFlags();
			__original(_out);
		}
	});

	::MoreFollowers.HooksMod.hook("scripts/ui/screens/world/world_campfire_screen", function(q)
	{
		q.m.MoreFollowers_IsPopupVisible <- false;
		q.m.MoreFollowers_PopupClosedTime <- 0.0;

		// Escape should only close the popup, not the campfire behind it. Both get the same key press, and
		// the popup may be faster and already closed by the time it arrives here.
		q.onModuleClosed = @(__original) function()
		{
			if (!this.m.MoreFollowers_IsPopupVisible && ::Time.getRealTimeF() - this.m.MoreFollowers_PopupClosedTime > 0.3)
			{
				__original();
			}
		}

		q.MoreFollowers_onPopupVisible <- function( _data )
		{
			this.m.MoreFollowers_IsPopupVisible = _data[0];

			if (!_data[0])
			{
				this.m.MoreFollowers_PopupClosedTime = ::Time.getRealTimeF();
			}
		}

		q.MoreFollowers_onDismissFollower <- function( _followerID )
		{
			if (this.isAnimating())
			{
				return;
			}

			local slot = ::World.Retinue.MoreFollowers_dismiss(_followerID);

			if (slot != null)
			{
				::World.State.updateTopbarAssets();
				this.updateAssets();
				// this.refresh() would rebuild and fade in the whole campfire, which flickers
				this.m.JSHandle.asyncCall("updateFollowerSlot", ::World.Retinue.getCurrentFollowersForUI()[slot]);
			}
		}
	});

	// Only when Retinue Promotions is installed: a dismissed follower loses their promotion, like a replaced one.
	if (::Hooks.hasMod("mod_retinue_ups"))
	{
		::MoreFollowers.HooksMod.hook("scripts/retinue/retinue_manager", function(q)
		{
			q.MoreFollowers_dismiss = @(__original) function( _followerID )
			{
				local slot = __original(_followerID);

				if (slot != null)
				{
					// only now, because the refund includes the price of the promotion
					this.ru_demote(this.getFollower(_followerID));
					::World.Assets.resetToDefaults();
				}

				return slot;
			}
		});
	}
});
