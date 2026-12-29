package states.transitions;

import flixel.addons.transition.TransitionData;

private typedef StickerPack = 
{
	artist:String,

	stickers:Array<String>,
	?soundFolder:String
}

class Stickerlings extends flixel.FlxSubState
{
	public static var packName(default, set):String = null;
	static var stickerPack:StickerPack;
	static function set_packName(p)
	{
		if (packName == p) return packName;

		stickerPack = haxe.Json.parse(Paths.getTextFromFile( Paths.json('menus/stickerpacks/$p') ));
		for (s in stickerPack.stickers) Paths.cacheBitmap('images/$s.png');
		return packName = p;
	}

	var __data:TransitionData;
	static var _customCamera:FlxCamera;
	static var __customCamInitialized:Bool = false;

	var transIn:Bool = false;
	static var lastStickers:Array<FlxSprite> = [];
	static var lastTimings:Array<FlxTimer> = [];
	var possibleSounds:Array<openfl.media.Sound> = [];

	public function new(data:TransitionData, transIn:Bool)
	{
		this.transIn = transIn;
		__data = data;
		packName ??= "default";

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

		var soundFolders:Array<String> = [];
		final stickerSoundsDir:String = 'stickers/';
		final soundsDir:String = Paths.getSharedPath('sounds/$stickerSoundsDir');

		for (f in FileSystem.readDirectory(soundsDir))
		{
			if (!FileSystem.isDirectory('$soundsDir$f')) continue;
			soundFolders.push(f);
		}

		final pickedFolder:String = '${FlxG.random.getObject(soundFolders)}/';
		for (s in FileSystem.readDirectory('$soundsDir$pickedFolder'))
		{
			if (FileSystem.isDirectory('$soundsDir$pickedFolder$s') || !s.endsWith('.${Paths.SOUND_EXT}')) continue;

			final soundName:String = '$stickerSoundsDir$pickedFolder${s.replace('.${Paths.SOUND_EXT}', "")}';
			possibleSounds.push(Paths.sound(soundName));
		}

		for (s in stickerPack.stickers) Paths.avoidDumping('images/$s.png');
		super();
	}	

	override function create()
	{
		super.create();
		FlxG.signals.preGameReset.add(() -> for (t in 0...lastTimings.length)
			lastTimings.pop()?.destroy()); // Uma limpeza é boa

		if (transIn)
		{
			for (i=>s in lastStickers)
			{
				add(s); s.revive();
				lastTimings[i].start(lastTimings[i].time, (_) -> 
				{
					s.visible = false;
					FlxG.sound.play(FlxG.random.getObject(possibleSounds));

					if (i == lastStickers.length - 1) closeCallback();
				});
			}
			return;
		}

		var curX:Float = -100; var curY:Float = -100;
		while (curX <= FlxG.width)
		{
			var lilSticker:FlxSprite = new FlxSprite(curX, curY, Paths.image( FlxG.random.getObject(stickerPack.stickers) ));
			lilSticker.visible = false;
			lilSticker.angle = FlxG.random.int(-60, 70);
			lilSticker.active = false;
			lilSticker.antialiasing = ClientPrefs.data.antialiasing;

			curX += lilSticker.width / 2;
			if (curX >= FlxG.width && curY <= FlxG.height)
			{
				curX = -100;
				curY += FlxG.random.float(70, 120);
			}
			lilSticker.scrollFactor.set();
			add(lilSticker);
		}

		FlxG.random.shuffle(members);

		var lastSticker:FlxSprite = new FlxSprite(0, 0, Paths.image( FlxG.random.getObject(stickerPack.stickers) ));
		lastSticker.screenCenter();
		lastSticker.visible = false;
		lastSticker.active = false;
		lastSticker.antialiasing = ClientPrefs.data.antialiasing;
		lastSticker.scrollFactor.set();
		add(lastSticker);

		final stickerBs:(FlxSprite, FlxTimer, Int)->Void = (sticker, stickerTimer, i) -> 
		{
			sticker.visible = true;
			FlxG.sound.play(FlxG.random.getObject(possibleSounds));

			final lastie:Bool = i == members.length - 1;
			final frameTimer:Int = lastie ? 2 : FlxG.random.int(0, 2);
			final lastTime:Float = stickerTimer.time;
			stickerTimer.start((1 / 24) * frameTimer, (tmr) -> 
			{
				final scale:Float = FlxG.random.float(0.97, 1.02);
				sticker.scale.set(scale, scale);
				tmr.time = lastTime; // Pra transição in funcionar certo

				if (!lastie) return;
				closeCallback();
			});
		};

		// Isso foi baseado em código da vslice, e o motivo de tanta bagunça é que
		// tentei meu melhor pra otimizar isso de forma que invés de timers nestados eu reuso existentes
		for (i=>s in members)
		{
			final sticker:FlxSprite = cast s;
			lastStickers.push(sticker);

			final stickerAction:FlxTimer->Void = (timer) -> stickerBs(sticker, timer, i);
			final stickerTimer:FlxTimer = i < lastTimings.length ? lastTimings[i] : new FlxTimer();

			stickerTimer.start(FlxMath.remapToRange(i, 0, members.length, 0, __data.duration - 0.1), stickerAction);
			if (!lastTimings.contains(stickerTimer))
			{
				lastTimings.push(stickerTimer);
				trace('first add timer $i');
			}
		}

		// BruhOliverLOL passou aq >:)
		// Entrosa não oliver - BerGP
	}

	override function destroy()
	{
		possibleSounds.resize(0);
		if (transIn)
		{
			lastStickers.resize(0);
			
			super.destroy();
			return;
		}

		for (s in members)
		{
			remove(s);
			s.kill();
		}

		super.destroy();
	}
}
