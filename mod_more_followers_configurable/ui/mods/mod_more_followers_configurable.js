"use strict";

(function ()
{
	var Screen = WorldCampfireScreen.prototype;
	var Module = WorldCampfireScreenMainDialogModule.prototype;

	// The base game loads a different image into the slot each time the mouse enters or leaves it, which flickers.
	// Here the highlighted image is always loaded and only shown or hidden.
	function addHighlight(_slot, _data, _i, _content)
	{
		var highlight = _content.createImage(Path.GFX + _data.Image + '_b.png', null, null, 'slot' + _i + ' opacity-almost-none no-pointer-events');

		// Retinue Promotions takes the last image directly in _content for the seat
		highlight.wrap('<div/>');

		// this also removes the tooltip's events, so it has to be bound again
		_slot.unbindTooltip();
		_slot.off('mouseover mouseout');
		_slot.bindTooltip({ contentType: 'follower', followerId: _data.ID === 'locked' ? _data.Slot : _data.ID });
		_slot.mouseenter(function ()
		{
			highlight.removeClass('opacity-almost-none');
		});
		_slot.mouseleave(function ()
		{
			highlight.addClass('opacity-almost-none');
		});
	}

	var createSlot = Module.createSlot;
	Module.createSlot = function (_data, _i, _content)
	{
		createSlot.call(this, _data, _i, _content);

		// besides this image, each slot has one without pointer events that covers up loading times
		var slot = _content.find('.slot' + _i).not('.no-pointer-events');

		if (slot.length === 0)
		{
			return;
		}

		addHighlight(slot, _data, _i, _content);

		if (_data.ID === 'free')
		{
			// otherwise a follower in front can cover the symbol completely, and the seat can't be clicked
			// (the front row is on 2, see the .css)
			_content.find('.slot' + _i).css('z-index', 3);
		}

		if (_data.ID === 'locked' || _data.ID === 'free')
		{
			return;
		}

		var self = this;

		slot.mousedown(function (_event)
		{
			if (_event.which === 3)
			{
				self.mParent.showDismissFollowerPopup(_data);
			}
		});
	};

	// replaces the images of a single slot, everything else stays as it is
	Screen.updateFollowerSlot = function (_data)
	{
		var module = this.mMainDialogModule;
		var content = module.mDialogContainer.findDialogContentContainer().find('.settlement-container');
		var images = '.slot' + _data.Slot;
		var elements = images + ', :has(' + images + ')';
		var old = content.children(elements);
		// later images are drawn on top, so the new ones have to go to the same place
		var next = old.last().next();

		old.remove();
		module.createSlot(_data, _data.Slot, content);

		if (next.length !== 0)
		{
			content.children(elements).insertBefore(next);
		}
	};

	Screen.showDismissFollowerPopup = function (_follower)
	{
		var self = this;
		var module = this.mMainDialogModule;

		// the seats can still be clicked while the hire window (mActiveModule) slides in or the campfire closes
		if (this.mActiveModule !== null || !module.isVisible() || module.mContainer.hasClass('velocity-animating') || this.mContainer.hasClass('velocity-animating'))
		{
			return;
		}

		this.closeDismissFollowerPopup();

		var popup = this.mContainer.createPopupDialog('Fire the Follower', null, null, 'dismiss-follower-popup');
		this.mDismissFollowerPopup = popup;
		this.notifyDismissFollowerPopupVisible(true);

		popup.addPopupDialogOkButton(function ()
		{
			self.closeDismissFollowerPopup();

			if (self.mSQHandle !== null)
			{
				SQ.call(self.mSQHandle, 'MoreFollowers_onDismissFollower', _follower.ID);
			}
		});

		popup.addPopupDialogCancelButton(function ()
		{
			self.closeDismissFollowerPopup();
		});

		var name = (_follower.Name || 'this follower').replace(/^The /, 'the ');
		var refund = _follower.Refund ? 'You get ' + Helper.numberWithCommas(_follower.Refund) + ' crowns back.' : 'You get no crowns back.';
		var content = $('<div class="dismiss-follower-text"/>');
		content.append($('<div class="title-font-normal font-bold font-color-title"/>').text('Fire ' + name + '?'));
		[refund, 'They will demand the full price to be rehired.'].forEach(function (_line)
		{
			content.append($('<div class="text-font-medium font-color-description font-style-normal"/>').text(_line));
		});
		popup.addPopupDialogContent(content);
	};

	// a quick left click after the right click still reaches the seat, although the popup covers it
	var notifyBackendSlotClicked = Screen.notifyBackendSlotClicked;
	Screen.notifyBackendSlotClicked = function (_data)
	{
		if (!this.mDismissFollowerPopup)
		{
			notifyBackendSlotClicked.call(this, _data);
		}
	};

	// next to the price in the hire window: what you get back for the follower who is replaced
	var showHireDialog = Screen.showHireDialog;
	Screen.showHireDialog = function (_data)
	{
		// opened by a quick right click before this window arrived
		this.closeDismissFollowerPopup();
		showHireDialog.call(this, _data);

		var costs = this.mHireDialogModule.mContainer.find('.is-initial-costs');
		costs.find('.replace-refund').remove();

		if (_data && _data.Refund)
		{
			costs.append('<div class="costs-label title-font-normal font-bold font-bottom-shadow font-color-title replace-refund">Refund</div>');

			var refund = $('<div class="l-costs-container replace-refund"/>');
			refund.append($('<img/>').attr('src', Path.GFX + Asset.ICON_ASSET_MONEY));
			refund.append($('<div class="label text-font-normal font-bottom-shadow font-color-description"/>').text(Helper.numberWithCommas(_data.Refund)));
			costs.append(refund);
		}
	};

	Screen.closeDismissFollowerPopup = function ()
	{
		if (this.mDismissFollowerPopup)
		{
			this.mDismissFollowerPopup.destroyPopupDialog();
			this.mDismissFollowerPopup = null;
			this.notifyDismissFollowerPopupVisible(false);
		}
	};

	Screen.notifyDismissFollowerPopupVisible = function (_isVisible)
	{
		if (this.mSQHandle !== null)
		{
			SQ.call(this.mSQHandle, 'MoreFollowers_onPopupVisible', [_isVisible]);
		}
	};

	// don't leave the popup behind when the campfire is closed while it is open
	['hide', 'hideAllDialogs'].forEach(function (_name)
	{
		var original = Screen[_name];
		Screen[_name] = function ()
		{
			this.closeDismissFollowerPopup();
			return original.apply(this, arguments);
		};
	});
})();
