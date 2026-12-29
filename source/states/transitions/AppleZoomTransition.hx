package states.transitions;

import flixel.addons.transition.TransitionData;

class AppleZoomTransition extends flixel.FlxSubState
{
	var transIn:Bool = false;
	static var _customCamera:FlxCamera;
	static var __customCamInitialized:Bool = false;

	var __data:TransitionData;
	static var trans:FlxSprite;
	var transFinished:Bool = false;

	public function new(data:TransitionData, transIn:Bool)
	{
		this.transIn = transIn;
		__data = data;
		super();

		switch (__data.cameraMode)
		{
			case TOP: camera = FlxG.cameras.list[FlxG.cameras.list.length - 1];
			case DEFAULT: camera = _parentState.camera;
			case NEW:
				if (!__customCamInitialized)
				{
					_customCamera = new FlxCamera(0, 0, FlxG.width, FlxG.height);
					__customCamInitialized = true;
				}
				camera = _customCamera;
		}
	}

	override function create()
	{
		super.create();
		if (__data.cameraMode != NEW) camera.stopFX();
		FlxG.signals.preGameReset.add(() -> 
		{ // Game reset fix
			remove(trans)/* .destroy() */;
			trans = null;
		});

		if (trans != null)
		{
			trace("recycled trans");
			trans.revive(); add(trans);
			doTransition();
			return;
		}

		trans = new FlxSprite();
		trans.frames = Paths.getSparrowAtlas('transitions/appleTrans');
		trans.animation.addByPrefix('trans', 'bizarro da silva', 30, false);
		trans.setGraphicSize(FlxG.width * 1.1, FlxG.height * 1.1); trans.updateHitbox();
		trans.screenCenter();
		trans.scrollFactor.set();
		trans.antialiasing = ClientPrefs.data.antialiasing;

		add(trans);
		doTransition();
	}

	inline function doTransition()
	{
		trans.animation.play('trans', true, transIn);
		trans.animation.onFinish.addOnce((_) -> 
		{
			remove(trans, true); trans.kill();
			if (!transIn) camera.fade(0.001);
			closeCallback();
		});
	}
}