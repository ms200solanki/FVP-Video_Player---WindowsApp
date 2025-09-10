
import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fvp/fvp.dart' as MdkVideoPlayer;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:fvp/fvp.dart' as fvp;
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

class Preferences
{
  static SharedPreferences? preferences;

  static prefinit() async {
    preferences = await SharedPreferences.getInstance();
  }
}

void main(List<String> args)
async
{

  WidgetsFlutterBinding.ensureInitialized();
  fvp.registerWith(options: {
    'video.decoders': ['D3D11', 'NVDEC', 'FFmpeg']
  });

  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS)
  {
    await windowManager.ensureInitialized();

    WindowOptions windowOptions = const WindowOptions(
      minimumSize: Size(800, 150), // Minimum window size
    );

    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  Preferences.prefinit();
  windowManager.ensureInitialized();
  // Agar Explorer se double-click hua hai to path args me aayega
  final filePath = args.isNotEmpty ? args[0] : null;

  runApp(MaterialApp(home: DemoVideo(filePath: filePath,),debugShowCheckedModeBanner: false,theme: ThemeData.dark(),),);
}

class DemoVideo extends StatefulWidget
{
  String? filePath;

  DemoVideo({super.key,this.filePath});

  @override
  State<DemoVideo> createState() => _DemoVideoState();
}

class _DemoVideoState extends State<DemoVideo>
{

  late VideoPlayerController _controller;

  // String path = r'C:\Users\Manish\Desktop\doona.mkv';
  // String path2 = r'C:\Users\Manish\Desktop\pirate.mkv';
  // String path3 = r'C:\Users\Manish\Desktop\moana.mkv';
  // String path4 = r'C:\Users\Manish\Desktop\doonas2.mkv';

  List subid = [];
  List audioid = [];

  bool isPlay = true;
  bool isPlaying = false;
  bool mute = false;

  double _volume = 0.5;

  int subindex = -1;

  int selected = 0;
  bool isDilogShow = false;

 Duration position = Duration.zero;   // live position
 Duration duration = Duration.zero;   // total duration

  bool isVideoComplete = false;

  @override
  void initState()
  {
    super.initState();

    WakelockPlus.enable();
    if(widget.filePath != null)
    {
      _controller = VideoPlayerController.file(File(widget.filePath!));
    }

    if(widget.filePath != null)
      {
        if(Preferences.preferences?.getBool('mute') == true)
        {
          _volume = Preferences.preferences!.getDouble('v')!.toDouble();
          _controller.setVolume(0.0);
        }
        else if(Preferences.preferences?.getDouble('v') == null)
        {
          _volume = Preferences.preferences!.getDouble('v')!.toDouble();
          _controller.setVolume(_volume);
          print('Else if Condition Chali!');
        }
        else
        {
          _volume = Preferences.preferences!.getDouble('v')!.toDouble();
          _controller.setVolume(Preferences.preferences!.getDouble('v')!.toDouble());
          print('Else Condition Chali!');
        }
      }

    if(widget.filePath != null)
      {
        _controller.initialize().then((value)
        {
          _controller.play();
          _loadAudiotrack();
          _loadSubtitles();

          _controller.setSubtitleTracks([]);
          print('setSubtitletrack Id = ${_controller.getActiveSubtitleTracks()}');
        },);
      }
   // _controller.play();

    // Listener lagao to position update ho
    if(widget.filePath != null)
      {
        _controller.addListener(()
        {
          setState(() {
            if (mounted)
            {
              setState(() {
                position = _controller.value.position;
                duration = _controller.value.duration;

              });
            }
          });

          if(_controller.value.isCompleted)
          {
            _controller.pause();
            isPlay = false;
            position = Duration.zero;
            duration = Duration.zero;
            isVideoComplete = true;
          }

        });
      }


    _setWindowTitle(
      widget.filePath != null
          ? widget.filePath!.split(RegExp(r'[\\/]+')).last.split('.').first
          : 'MVP');

    if(widget.filePath != null)
      {
        _ControlsAfterDelay();
        _startCursorTimer();
      }

    RawKeyboard.instance.addListener(_handleSpace);
    RawKeyboard.instance.addListener(_handleF11);
    RawKeyboard.instance.addListener(_handleEsc);
    RawKeyboard.instance.addListener(_handleMute);
    RawKeyboard.instance.addListener(_handleSub);
    RawKeyboard.instance.addListener(_handleVolume);
    RawKeyboard.instance.addListener(_handleSeek);
    RawKeyboard.instance.addListener(_handleVolumeWS);
    RawKeyboard.instance.addListener(_handleSeekAD);

    if(widget.filePath != null)
      {
        subtitleAction = () {
          print("Subtitle button pressed!");
        };
      }

  }

  void _setWindowTitle(String title)
  {
    windowManager.setTitle(title); // <-- ye line title change karti hai
  }

  void _handleSpace(RawKeyEvent event)
  {
      if(widget.filePath != null)
        {
          if (event is RawKeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.space)
          {

            if(mounted)
            {
              setState(() {
                if(isPlay == true)
                {
                  isPlay = false;
                  _controller.pause();
                  isPlaying = true;
                }
                else
                {
                  isPlay = true;
                  _controller.play();
                  isPlaying = false;
                }
                _ControlsAfterDelay();
                _startCursorTimer();
                isVideoComplete = false;
              });
            }

          }
        }
  }

  void _handleF11(RawKeyEvent event)
  async {

    if (event is RawKeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.f11)
      {
        await windowManager.setFullScreen(true);
        isFullscreen = true;
      }
  }

  void _handleEsc(RawKeyEvent event)
  async {

    if (event is RawKeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape)
    {
      await windowManager.setFullScreen(false);
      isFullscreen = false;
    }
  }

  void _handleMute(RawKeyEvent event)
  async {

    if(widget.filePath != null)
      {
        if (event is RawKeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.keyM)
        {
          if(_volume != 0.0)
          {
            if(Preferences.preferences?.getBool('mute') == false)
            {
              mute = true;
              _controller.setVolume(0.0);
              print('if condition call!');
              Preferences.preferences?.setBool('mute', true);
              setState(() {

              });
            }
            else
            {
              mute = false;
              _controller.setVolume(_volume);
              print('else condition call!');
              Preferences.preferences?.setBool('mute', false);
              setState(() {

              });
            }
          }
        }
      }
  }

  final GlobalKey subtitleButtonKey = GlobalKey();
  VoidCallback? subtitleAction;

  // void _handleSub(RawKeyEvent event)
  // async {
  //
  //   if (event is RawKeyDownEvent &&
  //       event.logicalKey == LogicalKeyboardKey.keyV)
  //   {
  //     final button = subtitleButtonKey.currentWidget as IconButton?;
  //     button?.onPressed?.call();
  //
  //   }
  //
  // }

  bool _isDialogOpen = false;
  void _handleSub(RawKeyEvent event) async
  {
    if(widget.filePath != null)
      {
        if (event is RawKeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.keyV &&
            !_isDialogOpen)
        {

          _isDialogOpen = true; // mark dialog as open


          await showDialog(barrierColor: Colors.transparent,
            context: context,
            builder: (context) {
              return Align(
                alignment: Alignment.bottomCenter, // bottom center me align
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 30), // thoda upar uthane ke liye
                  child: StatefulBuilder(builder: (context, setModemState) {

                    return LayoutBuilder(builder: (context, constraints) {

                      return SafeArea(child: Container(height: MediaQuery.of(context).size.height*0.4,decoration: BoxDecoration(border: Border(left: BorderSide(color: Colors.white24,width: 1),right: BorderSide(color: Colors.white24,width: 1),top: BorderSide(color: Colors.white24,width: 1),bottom: BorderSide(color: Colors.white24,width: 1),)),width: MediaQuery.of(context).size.width*0.4,
                        child: Material(
                          child: CustomScrollView(slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(children: [
                                  SizedBox(height: 5),
                                  Text('Audio Track & Subtitle', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                  SizedBox(height: 10),
                                  DefaultTabController(length: 2, child: Column(children: [
                                    TabBar(
                                      indicatorColor: Colors.orange,
                                      labelColor: Colors.orange,
                                      unselectedLabelColor: Colors.white,
                                      tabs: [
                                        Tab(text: 'Audio'),
                                        Tab(text: 'Subtitle'),
                                      ],onTap: (value) {
                                      setModemState(() {
                                        selected = value;
                                        print('Selected = ${selected}');
                                      });
                                    },
                                    ),
                                  ],),),
                                ],),
                              ),
                            ),
                            selected == 0 ? SliverList(delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                return ListTile(title: Text('Disable Audio:'),trailing: mute == true || _volume == 0.0 ? Icon(Icons.check) : null,onTap: () {
                                  setState(() {
                                    _controller.setVolume(0.0);
                                    mute = true;
                                  });
                                  Navigator.of(context).pop();
                                },);
                              },
                              childCount: 1, // jitne chaho utne items
                            ),) : SliverList(delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                return ListTile(title: Text('Disable Subtitle:'),onTap: () {
                                  setState(() {
                                    subindex = -1;
                                    _controller.setSubtitleTracks([-1]);
                                  });
                                  Navigator.of(context).pop();
                                },trailing: subindex == -1 ? Icon(Icons.check) : null,);
                              },
                              childCount: 1, // jitne chaho utne items
                            ),),
                            selected == 0 ? SliverList(
                              delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                  return ListTile(title: Text('Track $index - [${audioid[index]}]'),onTap: () {

                                    setState(() {
                                      _controller.setAudioTracks([index]);
                                    });
                                    Navigator.of(context).pop();

                                  },trailing: index == _controller.getActiveAudioTracks()!.first.toInt() && mute == false && _volume != 0.0 ? Icon(Icons.check,color: Colors.greenAccent,) : null,);
                                },
                                childCount: audioid.length, // jitne chaho utne items
                              ),
                            ) : SliverList(
                              delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                  return ListTile(title: Text('${subid[index]}'),onTap: () {
                                    setState(() {
                                      subindex = index;
                                      _controller.setSubtitleTracks([index]);
                                    });
                                    Navigator.of(context).pop();
                                  },trailing: subindex == index ? Icon(Icons.check,color: Colors.greenAccent,) : null,);
                                },
                                childCount: subid.length, // jitne chaho utne items
                              ),
                            ),

                          ]),),),);

                    },);

                  },),
                ),
              );
            },
          ).then((value) {
            setState(() {
              selected = 0;
            });
          },);

          _isDialogOpen = false; // mark dialog as closed after it is dismissed

        }
      }
  }

  bool isSeek = false;
  bool _showvolume = false;
  String volumeType = '';

  void _handleVolume(RawKeyEvent event) async
  {

    if(widget.filePath != null)
      {
        if(isVideoComplete == false || widget.filePath != null)
        {
          if(_isDialogOpen == false)
          {
            if (event is RawKeyDownEvent)
            {
              if (event.logicalKey == LogicalKeyboardKey.arrowUp)
              {
                if((_volume*100).round() < 100)
                {
                  setState(() {
                    _volume = (_volume + 0.05).clamp(0.0, 1.0);
                    if(Preferences.preferences?.getBool('mute') == false || Preferences.preferences?.getBool('mute') == null)
                    {
                      _controller.setVolume(_volume);
                    }

                    Preferences.preferences?.setDouble('v', _volume);
                    isSeek = false;
                    print('Seek Volume Type = ${isSeek}');
                    volumeType = 'audio';
                    _showvolume = true;
                    delay();
                  });
                }
                // Volume UP

              }
              else if (event.logicalKey == LogicalKeyboardKey.arrowDown)
              {
                // Volume DOWN
                setState(() {
                  _volume = (_volume - 0.05).clamp(0.0, 1.0);
                  if(Preferences.preferences?.getBool('mute') == false || Preferences.preferences?.getBool('mute') == null)
                  {
                    _controller.setVolume(_volume);
                  }
                  Preferences.preferences?.setDouble('v', _volume);
                  isSeek = false;
                  volumeType = 'audio';
                  _showvolume = true;
                  print('Seek Volume Type = ${isSeek}');
                  delay();
                });

              }
            }

          }
        }
      }

  }
  void _handleVolumeWS(RawKeyEvent event) async
  {
      if(widget.filePath != null)
        {
          if(isVideoComplete == false || widget.filePath != null)
          {
            if(_isDialogOpen == false)
            {
              if (event is RawKeyDownEvent)
              {
                if (event.logicalKey == LogicalKeyboardKey.keyW)
                {
                  if((_volume*100).round() < 100)
                  {
                    setState(() {
                      _volume = (_volume + 0.05).clamp(0.0, 1.0);
                      if(Preferences.preferences?.getBool('mute') == false || Preferences.preferences?.getBool('mute') == null)
                      {
                        _controller.setVolume(_volume);
                      }

                      Preferences.preferences?.setDouble('v', _volume);
                      isSeek = false;
                      print('Seek Volume Type = ${isSeek}');
                      volumeType = 'audio';
                      _showvolume = true;
                      delay();
                    });
                  }
                  // Volume UP

                }
                else if (event.logicalKey == LogicalKeyboardKey.keyS)
                {
                  // Volume DOWN
                  setState(() {
                    _volume = (_volume - 0.05).clamp(0.0, 1.0);
                    if(Preferences.preferences?.getBool('mute') == false || Preferences.preferences?.getBool('mute') == null)
                    {
                      _controller.setVolume(_volume);
                    }
                    Preferences.preferences?.setDouble('v', _volume);
                    isSeek = false;
                    volumeType = 'audio';
                    _showvolume = true;
                    print('Seek Volume Type = ${isSeek}');
                    delay();
                  });

                }
              }

            }
          }

        }
  }

  void _handleSeek(RawKeyEvent event) async
  {
      if(widget.filePath != null)
        {
          if(isVideoComplete == false || widget.filePath != null)
          {
            if(_isDialogOpen == false)
            {
              if (event is RawKeyDownEvent)
              {
                final currentPosition = _controller.value.position;
                final totalDuration = _controller.value.duration;

                if (totalDuration == null || totalDuration.inSeconds == 0) return; // video not loaded

                // Step = % of total duration
               // final step = Duration(seconds: (totalDuration.inSeconds * 0.003).round());

                final stepMs =
                (duration.inMilliseconds * 0.003).round().clamp(400, 27000);
                final step = Duration(milliseconds: stepMs);

                if (event.logicalKey == LogicalKeyboardKey.arrowRight)
                {
                  _showvolume = true;
                  // Seek forward
                  final newPosition = currentPosition + step;

                  await _controller.seekTo(
                    newPosition > totalDuration ? totalDuration : newPosition,
                  );

                  if(isPlay == false)
                  {
                    if(_controller.value.isInitialized)
                    {
                      Timer(Duration(milliseconds: 200), () {
                        setState(() {

                        });
                      },);
                    }
                    print('Playing nahi hai!');
                  }

                  delay();
                  isSeek = true;
                  print('Seek Seek = ${isSeek}');

                }
                else if (event.logicalKey == LogicalKeyboardKey.arrowLeft)
                {
                  _showvolume = true;
                  // Seek backward
                  final newPosition = currentPosition - step;

                  await _controller.seekTo(
                    newPosition < Duration.zero ? Duration.zero : newPosition,
                  );

                  if(isPlay == false)
                  {
                    if(_controller.value.isInitialized)
                    {
                      Timer(Duration(milliseconds: 200), () {
                        setState(() {

                        });
                      },);
                    }
                    print('Playing nahi hai!');
                  }

                  delay();
                  isSeek = true;
                  print('Seek Seek = ${isSeek}');

                }

              }

            }
          }
        }
  }
  void _handleSeekAD(RawKeyEvent event) async
  {
      if(widget.filePath != null)
        {
          if(isVideoComplete == false || widget.filePath != null)
          {
            if(_isDialogOpen == false)
            {
              if (event is RawKeyDownEvent)
              {
                final currentPosition = _controller.value.position;
                final totalDuration = _controller.value.duration;

                if (totalDuration == null || totalDuration.inSeconds == 0) return; // video not loaded

                // Step = % of total duration
               // final step = Duration(seconds: (totalDuration.inSeconds * 0.003).round());

                final stepMs =
                (duration.inMilliseconds * 0.003).round().clamp(400, 27000);
                final step = Duration(milliseconds: stepMs);

                if (event.logicalKey == LogicalKeyboardKey.keyD)
                {
                  _showvolume = true;
                  // Seek forward
                  final newPosition = currentPosition + step;

                  await _controller.seekTo(
                    newPosition > totalDuration ? totalDuration : newPosition,
                  );

                  if(isPlay == false)
                  {
                    if(_controller.value.isInitialized)
                    {
                      Timer(Duration(milliseconds: 200), () {
                        setState(() {

                        });
                      },);
                    }
                    print('Playing nahi hai!');
                  }

                  delay();
                  isSeek = true;
                  print('Seek Seek = ${isSeek}');

                }
                else if (event.logicalKey == LogicalKeyboardKey.keyA)
                {
                  _showvolume = true;
                  // Seek backward
                  final newPosition = currentPosition - step;

                  await _controller.seekTo(
                    newPosition < Duration.zero ? Duration.zero : newPosition,
                  );

                  if(isPlay == false)
                  {
                    if(_controller.value.isInitialized)
                    {
                      Timer(Duration(milliseconds: 200), () {
                        setState(() {

                        });
                      },);
                    }
                    print('Playing nahi hai!');
                  }

                  delay();
                  isSeek = true;
                  print('Seek Seek = ${isSeek}');

                }

              }

            }
          }
        }
  }

  Timer? sv;
  void delay()
  {
    sv?.cancel();

    sv = Timer(const Duration(seconds: 1), () {
      if (_showvolume == true) {
        setState(() {
          _showvolume = false;
        });
      }
    });
  }

  @override
  void dispose()
  {
    _controller.dispose();
    super.dispose();
  }

  void _loadSubtitles() async
  {
    subid.clear();
    var info = await _controller.getMediaInfo();

    if (info?.subtitle != null && info!.subtitle!.isNotEmpty)
    {
      for (var subtitle in info.subtitle!)
      {
        // metadata map me language key hai
        var language = subtitle.metadata?['language'];
        var index = subtitle.index;
        // print('language: ${language}');

        subid.add(language);
       // print('Subid list length = ${subid.length}');
      }

    }

  }

  void _loadAudiotrack() async
  {
    audioid.clear();
    var info = await _controller.getMediaInfo();

    if (info?.audio != null && info!.audio!.isNotEmpty)
    {
      for (var track in info.audio!)
      {
        // metadata map me language key hai
        var language = track.metadata?['language'];
        var index = track.index;
        // print('language: ${language}');
       // print('AudioTrack length = ${info.audio!.length}');

        audioid.add(language);
       // print('audioid list length  ${audioid.length}');
      }

    }


  }

  String _formatDuration(Duration duration)
  {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    final twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return '${duration.inHours > 0 ? '${twoDigits(duration.inHours)}:' : ''}$twoDigitMinutes:$twoDigitSeconds';
  }

  bool isFullscreen = false;

  void _toggleFullscreen() async
  {
    if (isFullscreen) {
      await windowManager.setFullScreen(false);
    } else {
      await windowManager.setFullScreen(true);
    }
    setState(() {
      isFullscreen = !isFullscreen;
    });
  }

  bool _showControls = true;

  Timer? _hideTimer;
  void _ControlsAfterDelay()
  {
    _hideTimer?.cancel();
    _hideTimer = Timer(Duration(seconds: 2), () async {
      if (mounted && isPlay == true) {
        setState(() {
          _showControls = false;
        });

      }
    });

  }

  bool _showCursor = true; // Cursor visibility
  Timer? _cursorHideTimer;
  // Restart cursor timer
  void _startCursorTimer()
  {
    _cursorHideTimer?.cancel();
    if(_showControls == true)
    {
      setState(() => _showCursor = true);
    }
    if(isPlay == true)
    {
      _cursorHideTimer = Timer(const Duration(seconds: 2), () {
        setState(() => _showCursor = false);
      });
    }
  }

  void _onUserInteraction()
  {
    setState(() {
      _showControls = true;
    });
    _ControlsAfterDelay();
  }

  Future<void> pickVideo() async
  {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.video,
    );

    if(widget.filePath != null)
      {
          _controller.dispose();
          position = Duration.zero;
          duration = Duration.zero;
          isPlay = true;
          isPlaying = true;

          if(mounted)
            {
                Navigator.pop(context);
            }
      }

    if (result != null && result.files.single.path != null)
    {

      widget.filePath = result.files.single.path!;

      if(widget.filePath != null)
      {
        _controller = VideoPlayerController.file(File(widget.filePath!));
      }

      _controller.play();

      if(widget.filePath != null)
      {
        if(Preferences.preferences?.getBool('mute') == true)
        {
          _volume = Preferences.preferences!.getDouble('v')!.toDouble();
          _controller.setVolume(0.0);
        }
        else if(Preferences.preferences?.getDouble('v') == null)
        {
          _volume = Preferences.preferences!.getDouble('v')!.toDouble();
          _controller.setVolume(_volume);
          print('Else if Condition Chali!');
        }
        else
        {
          _volume = Preferences.preferences!.getDouble('v')!.toDouble();
          _controller.setVolume(Preferences.preferences!.getDouble('v')!.toDouble());
          print('Else Condition Chali!');
        }
      }

      if(widget.filePath != null)
      {
        _controller.initialize().then((value)
        {
          _loadAudiotrack();
          _loadSubtitles();

          _controller.setSubtitleTracks([]);
          print('setSubtitletrack Id = ${_controller.getActiveSubtitleTracks()}');
        },);
      }
      // _controller.play();

      // Listener lagao to position update ho
      if(widget.filePath != null)
      {
        _controller.addListener(()
        {
          setState(() {
            if (mounted)
            {
              setState(() {
                position = _controller.value.position;
                duration = _controller.value.duration;

              });
            }
          });

          if(_controller.value.isCompleted)
          {
            _controller.pause();
            isPlay = false;
            position = Duration.zero;
            duration = Duration.zero;
            isVideoComplete = true;
          }

        });
      }


      _setWindowTitle(
          widget.filePath != null
              ? widget.filePath!.split(RegExp(r'[\\/]+')).last.split('.').first
              : 'MVP');

      if(widget.filePath != null)
      {
        _ControlsAfterDelay();
        _startCursorTimer();
      }

      // if(widget.filePath != null)
      // {
      //   RawKeyboard.instance.addListener(_handleSpace);
      //   RawKeyboard.instance.addListener(_handleF11);
      //   RawKeyboard.instance.addListener(_handleEsc);
      //   RawKeyboard.instance.addListener(_handleMute);
      //   RawKeyboard.instance.addListener(_handleSub);
      //   RawKeyboard.instance.addListener(_handleVolume);
      //   RawKeyboard.instance.addListener(_handleSeek);
      //   RawKeyboard.instance.addListener(_handleVolumeWS);
      //   RawKeyboard.instance.addListener(_handleSeekAD);
      //   subtitleAction = () {
      //     print("Subtitle button pressed!");
      //   };
      // }

    }
  }

  @override
  Widget build(BuildContext context)
  {
    return FocusScope(child: Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return MouseRegion(onHover: (event)
            {

              setState(() {
                _onUserInteraction();
                _startCursorTimer();
              });

            },cursor: _showCursor
                ? SystemMouseCursors.basic
                : SystemMouseCursors.none,child: widget.filePath != null ? GestureDetector(behavior: HitTestBehavior.opaque,child: Stack(
              children: [
                Listener(onPointerSignal: (event)
                {
                  if (event is PointerScrollEvent)
                  {
                    setState(() {
                      if (event.scrollDelta.dy < 0)
                      {
                        // Scroll up -> Volume up
                        _volume = (_volume + 0.02).clamp(0.0, 1.0);
                        isSeek = false;
                        print('Seek Volume Type = ${isSeek}');
                        volumeType = 'audio';
                        _showvolume = true;
                        delay();
                        Preferences.preferences?.setDouble('v', _volume);
                      }
                      else if (event.scrollDelta.dy > 0)
                      {
                        // Scroll down -> Volume down
                        _volume = (_volume - 0.02).clamp(0.0, 1.0);
                        isSeek = false;
                        print('Seek Volume Type = ${isSeek}');
                        volumeType = 'audio';
                        _showvolume = true;
                        delay();
                        Preferences.preferences?.setDouble('v', _volume);
                      }
                      if(Preferences.preferences?.getBool('mute') == false || Preferences.preferences?.getBool('mute') == null)
                        {
                          _controller.setVolume(_volume);
                        }
                      print("Volume: $_volume");
                    });
                  }

                },child: isVideoComplete == true ? SizedBox() : GestureDetector(onTap: ()
                {

                  if(isVideoComplete == false)
                  {
                    setState(()
                    {
                      if(_showControls == false)
                      {
                        _showControls = true;
                        print('_ShowControlls = ${_showControls}');
                      }
                      else
                      {
                        _showControls = false;
                        print('_ShowControlls = ${_showControls}');
                      }
                      _showCursor = true;
                    });
                  }

                  _ControlsAfterDelay();
                  _startCursorTimer();

                },
                  // yah screen par press karne se swipe up-down hoga or 2 finger swipe up-down se bhi /100% vertical(yani sidha hi swipe)
                  /* onPanUpdate: (details)
                  {
                    double dx = details.delta.dx.abs();
                    double dy = details.delta.dy.abs();

                    // Only process if there's actual vertical movement
                    if (dy < 1.0) return;

                    // Strict vertical check - horizontal should be almost zero
                    if (dx > 2.0 || dx / dy > 0.05) return;

                    print('Pure vertical swipe only!');

                    if(details.delta.dy < 0)
                      {
                        if((_volume*100).round() < 100)
                        {
                          setState(() {
                            _volume = (_volume + 0.01).clamp(0, 100);
                            _controller.setVolume(_volume);

                            Preferences.preferences?.setDouble('v', _volume);
                            isSeek = false;
                            print('Seek Volume Type = ${isSeek}');
                            volumeType = 'audio';
                            _showvolume = true;
                            delay();
                          });
                        }
                      }
                    else if(details.delta.dy > 0)
                      {
                        setState(() {
                          _volume = (_volume - 0.01).clamp(0, 100);
                          _controller.setVolume(_volume);
                          Preferences.preferences?.setDouble('v', _volume);
                          isSeek = false;
                          volumeType = 'audio';
                          _showvolume = true;
                          print('Seek Volume Type = ${isSeek}');
                          delay();
                        });
                      }

                  },*/
                  // yah sirf 2 finger se swipe up-down hoga /100% vertical(yani sidha hi swipe)
                  onScaleUpdate: (details)
                  {
                    // केवल 2 उंगलियाँ
                    if (details.pointerCount != 2) return;

                    double dx = details.focalPointDelta.dx.abs();
                    double dy = details.focalPointDelta.dy.abs();

                    // बहुत छोटा vertical movement ignore करें
                    if (dy < 1.0) return;

                    // Horizontal movement ज्यादा हो तो ignore करें
                    if (dx > 2.0 || dx / dy > 0.05) return;

                    print('दो उंगलियों से बिल्कुल vertical swipe!');

                    setState(()
                    {

                      if (details.focalPointDelta.dy < 0)
                      {
                        if(_volume <= 1.0)
                          {
                            // Swipe up
                            _volume = (_volume + 0.01).clamp(0, 100);

                            _controller.setVolume(_volume);
                          }
                        Preferences.preferences?.setDouble('v', _volume);
                        isSeek = false;
                        volumeType = 'audio';
                        _showvolume = true;
                      }
                      else
                      {
                        // Swipe down
                        _volume = (_volume - 0.01).clamp(0, 100);

                        _controller.setVolume(_volume);
                        Preferences.preferences?.setDouble('v', _volume);
                        isSeek = false;
                        volumeType = 'audio';
                        _showvolume = true;
                      }

                      delay();
                    });

                  },onDoubleTap: _toggleFullscreen,child: Center(
                  child: _controller.value.isInitialized ? Container(height: double.infinity,width: double.infinity,color: Colors.transparent,child: Center(child: AspectRatio(aspectRatio: _controller.value.aspectRatio,child: VideoPlayer(_controller,),),),) : SizedBox(),
                ),),),
                _showControls == false ? SizedBox() : Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),height: 100,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Slider
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 0.5,
                            thumbShape:
                            const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                            overlayShape:
                            const RoundSliderOverlayShape(overlayRadius: 16.0),
                          ),
                          child: Listener(onPointerSignal: (pointerSignal)
                          {
                            _showControls = true;
                            _showCursor = true;

                              if (pointerSignal is PointerScrollEvent)
                              {
                                final currentPosition = _controller.value.position;
                                final totalDuration = _controller.value.duration;

                                if (totalDuration == null || totalDuration.inSeconds == 0) return; // video not loaded

                                // Dynamic step (0.3% of total video length)
                               // final step = Duration(seconds: (totalDuration.inSeconds * 0.003).round());

                                final stepMs =
                                (duration.inMilliseconds * 0.003).round().clamp(400, 27000);
                                final step = Duration(milliseconds: stepMs);

                                if (pointerSignal.scrollDelta.dy < 0)
                                {
                                  // Scroll up → forward
                                  final newMs = (currentPosition.inMilliseconds + step.inMilliseconds)
                                      .clamp(0, totalDuration.inMilliseconds);
                                  final newPosition = Duration(milliseconds: newMs.toInt());

                                  _controller.seekTo(newPosition);
                                  setState(() => position = newPosition);

                                  if(isPlay == false)
                                  {
                                    if (_controller.value.isInitialized)
                                    {
                                      Timer(const Duration(milliseconds: 200), () {
                                        setState(() {});
                                      });
                                    }
                                  }
                                }
                                else if (pointerSignal.scrollDelta.dy > 0)
                                {
                                  // Scroll down → backward
                                  final newMs = (currentPosition.inMilliseconds - step.inMilliseconds)
                                      .clamp(0, totalDuration.inMilliseconds);
                                  final newPosition = Duration(milliseconds: newMs.toInt());

                                  _controller.seekTo(newPosition);
                                  setState(() => position = newPosition);

                                  if(isPlay == false)
                                  {
                                    if (_controller.value.isInitialized)
                                    {
                                      Timer(const Duration(milliseconds: 200), () {
                                        setState(() {});
                                      });
                                    }
                                  }
                                }
                              }

                            _ControlsAfterDelay();
                            _startCursorTimer();
                          },child: Slider(
                            activeColor: isVideoComplete == true ? Colors.grey : Colors.lightBlueAccent,
                            inactiveColor: Colors.white38,
                            min: 0,
                            max: duration.inMilliseconds.toDouble(),
                            value: position.inMilliseconds.clamp(0, duration.inMilliseconds).toDouble(),
                            onChanged: (value)
                            {
                              _showControls = true;
                              _showCursor = true;
                              setState(() {
                                isPlay = false;
                                _controller.pause();
                                _controller.seekTo(Duration(milliseconds: value.toInt()));
                                _controller.setPlaybackSpeed(1.0);
                              });

                            },
                            onChangeEnd: (value)
                            {
                              setState(() {
                                if(isPlaying == false)
                                {
                                  isPlay = true;
                                  _controller.play();
                                  _controller.setPlaybackSpeed(1.0);
                                }
                              });
                              _ControlsAfterDelay();
                              _startCursorTimer();
                            },
                          ),),
                        ),
                        // Controls Row
                        LayoutBuilder(
                          builder: (context, constraints) {
                            return Stack(children: [Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                IconButton(
                                  onPressed: () {


                                     setState(() {
                                        if(isPlay == true)
                                        {
                                          isPlay = false;
                                          _controller.pause();
                                          isPlaying = true;
                                        }
                                        else
                                        {
                                          isPlay = true;
                                          _controller.play();
                                          isPlaying = false;
                                        }
                                        _ControlsAfterDelay();
                                        isVideoComplete = false;
                                      });

                                  },
                                  icon: Icon(
                                    isPlay == true ? Icons.pause : Icons.play_arrow,
                                    size: 30,color: Colors.white,
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    '${_formatDuration(position)} / ${_formatDuration(duration)}',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                                Flexible(child: SizedBox(width: 10,),),
                                Flexible(child: IconButton(
                                  onPressed: () async {

                                    if(_volume != 0.0)
                                    {
                                      if(Preferences.preferences?.getBool('mute') == false || Preferences.preferences?.getBool('mute') == null)
                                      {
                                        mute = true;
                                        _controller.setVolume(0.0);
                                        Preferences.preferences?.setBool('mute', true);
                                        print('mute = ${mute}');
                                      }
                                      else
                                      {
                                        mute = false;
                                        _controller.setVolume(_volume);
                                        Preferences.preferences?.setBool('mute', false);
                                        print('mute = ${mute}');
                                      }
                                    }

                                    setState(() {});
                                  },
                                  icon: Icon(
                                    Preferences.preferences!.getDouble('v')!.toDouble() == 0.0 || Preferences.preferences?.getBool('mute') == true ? Icons.volume_off : Icons.volume_up,
                                    size: 30,color: Colors.white,
                                  ),
                                ),),
                                Flexible(child: Text('${(_volume*100).round()}')),
                                Flexible(child: Container(width: 100,child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 0.5,
                                    thumbShape:
                                    const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                                    overlayShape:
                                    const RoundSliderOverlayShape(overlayRadius: 16.0),
                                  ),
                                  child: Listener(onPointerSignal: (event)
                                  {
                                    _showControls = true;
                                    _showCursor = true;
                                    if (event is PointerScrollEvent)
                                    {
                                      setState(() {
                                        // Scroll up -> volume बढ़ेगा
                                        if (event.scrollDelta.dy < 0)
                                        {
                                          _volume = (_volume + 0.05).clamp(0.0, 1.0);
                                        }
                                        // Scroll down -> volume घटेगा
                                        else if (event.scrollDelta.dy > 0)
                                        {
                                          _volume = (_volume - 0.05).clamp(0.0, 1.0);
                                        }

                                        if(Preferences.preferences?.getBool('mute') == false || Preferences.preferences?.getBool('mute') == null)
                                          {
                                            _controller.setVolume(_volume);
                                          }
                                        Preferences.preferences?.setDouble('v', _volume);

                                        isSeek = false;
                                        volumeType = 'audio';
                                        _showvolume = true;

                                        print("Volume = ${( _volume * 100 ).round()}%");
                                        delay();
                                      });
                                    }
                                    _ControlsAfterDelay();
                                    _startCursorTimer();

                                  },child: Slider(
                                    activeColor: Colors.white,
                                    inactiveColor: Colors.white60,
                                    min: 0.0,
                                    max: 1.0,
                                    value: _volume.clamp(0, 1.0),
                                    onChanged: (value) {

                                      _showCursor = true;
                                      _showControls = true;
                                      setState(() {
                                        _volume = value;
                                        if(Preferences.preferences?.getBool('mute') == false || Preferences.preferences?.getBool('mute') == null)
                                          {
                                            _controller.setVolume(_volume);
                                          }
                                        if((_volume*100).round() <= 100)
                                        {
                                          Preferences.preferences?.setDouble('v', _volume);
                                        }
                                        print('Preferences Volume = ${Preferences.preferences?.getDouble('v')}');
                                      });
                                      _ControlsAfterDelay();
                                      _startCursorTimer();

                                    },
                                  ),),
                                ),),),
                                Flexible(child: SizedBox(width: 10,),),
                                Flexible(child: IconButton(onPressed: isVideoComplete == true ? null : () {


                                  isDilogShow = true;
                                  showDialog(barrierColor: Colors.transparent,
                                    context: context,
                                    builder: (context) {
                                      return Align(
                                        alignment: Alignment.bottomCenter, // bottom center me align
                                        child: Padding(
                                          padding: const EdgeInsets.only(bottom: 30), // thoda upar uthane ke liye
                                          child: StatefulBuilder(builder: (context, setModemState) {

                                            return LayoutBuilder(builder: (context, constraints) {

                                              return SafeArea(child: Container(height: MediaQuery.of(context).size.height*0.4,decoration: BoxDecoration(border: Border(left: BorderSide(color: Colors.white24,width: 1),right: BorderSide(color: Colors.white24,width: 1),top: BorderSide(color: Colors.white24,width: 1),bottom: BorderSide(color: Colors.white24,width: 1),)),width: MediaQuery.of(context).size.width*0.4,
                                                child: Material(
                                                  child: CustomScrollView(slivers: [
                                                    SliverToBoxAdapter(
                                                      child: Padding(
                                                        padding: const EdgeInsets.all(16.0),
                                                        child: Column(children: [
                                                          SizedBox(height: 5),
                                                          Text('Audio Track & Subtitle', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                                          SizedBox(height: 10),
                                                          DefaultTabController(length: 2, child: Column(children: [
                                                            TabBar(
                                                              indicatorColor: Colors.orange,
                                                              labelColor: Colors.orange,
                                                              unselectedLabelColor: Colors.white,
                                                              tabs: [
                                                                Tab(text: 'Audio'),
                                                                Tab(text: 'Subtitle'),
                                                              ],onTap: (value) {
                                                              setModemState(() {
                                                                selected = value;
                                                                print('Selected = ${selected}');
                                                              });
                                                            },
                                                            ),
                                                          ],),),
                                                        ],),
                                                      ),
                                                    ),
                                                    selected == 0 ? SliverList(delegate: SliverChildBuilderDelegate(
                                                          (context, index) {
                                                        return ListTile(title: Text('Disable Audio:'),trailing: mute == true || _volume == 0.0 ? Icon(Icons.check) : null,onTap: () {
                                                          setState(() {
                                                            _controller.setVolume(0.0);
                                                            mute = true;
                                                          });
                                                          Navigator.of(context).pop();
                                                        },);
                                                      },
                                                      childCount: 1, // jitne chaho utne items
                                                    ),) : SliverList(delegate: SliverChildBuilderDelegate(
                                                          (context, index) {
                                                        return ListTile(title: Text('Disable Subtitle:'),onTap: () {
                                                          setState(() {
                                                            subindex = -1;
                                                            _controller.setSubtitleTracks([-1]);
                                                          });
                                                          Navigator.of(context).pop();
                                                        },trailing: subindex == -1 ? Icon(Icons.check) : null,);
                                                      },
                                                      childCount: 1, // jitne chaho utne items
                                                    ),),
                                                    selected == 0 ? SliverList(
                                                      delegate: SliverChildBuilderDelegate(
                                                            (context, index) {
                                                          return ListTile(title: Text('Track $index - [${audioid[index]}]'),onTap: () {

                                                            setState(() {
                                                             // audioindex = '${index}';
                                                              _controller.setAudioTracks([index]);
                                                            });
                                                            Navigator.of(context).pop();

                                                          },trailing: index == _controller.getActiveAudioTracks()!.first.toInt() && mute == false && _volume != 0.0 ? Icon(Icons.check,color: Colors.greenAccent,) : null,);
                                                        },
                                                        childCount: audioid.length, // jitne chaho utne items
                                                      ),
                                                    ) : SliverList(
                                                      delegate: SliverChildBuilderDelegate(
                                                            (context, index) {
                                                          return ListTile(title: Text('${subid[index]}'),onTap: () {
                                                            setState(() {
                                                              subindex = index;
                                                              _controller.setSubtitleTracks([index]);
                                                            });
                                                            Navigator.of(context).pop();
                                                          },trailing: subindex == index ? Icon(Icons.check,color: Colors.greenAccent,) : null,);
                                                        },
                                                        childCount: subid.length, // jitne chaho utne items
                                                      ),
                                                    ),

                                                  ]),),),);

                                            },);

                                          },),
                                        ),
                                      );
                                    },
                                  ).then((value) {
                                    setState(() {
                                      selected = 0;
                                      isDilogShow = false;
                                    });
                                  },);


                                }, icon: Icon(Icons.subtitles,color:isVideoComplete == true ? null : Colors.white,),),),
                              ],
                            ),Row(mainAxisAlignment: MainAxisAlignment.end,children: [IconButton(onPressed: () {
                              
                              showDialog(barrierColor: Colors.transparent,context: context, builder: (context) {
                                return Align(alignment: Alignment.bottomRight,child: Padding(padding: EdgeInsets.only(bottom: 8,right: 115),child: Container(height: 50,width: 100,child: ElevatedButton(onPressed: () => pickVideo(), child: Text('Import')),),),);
                              },);
                              
                            }, icon: Icon(Icons.more_vert,size: 27,color: Colors.white,)),IconButton(onPressed: () {
                              setState(() {
                                _toggleFullscreen();
                              });
                            }, icon: Icon( isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen,size: 30,color: Colors.white,)),SizedBox(width: 10,)],),],);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                Align(alignment: Alignment.topRight,child: Padding(padding: EdgeInsets.only(right: MediaQuery.of(context).size.width*0.1,top: MediaQuery.of(context).size.height*0.1),child: _showvolume == true ? Container(height: 50,child: isSeek == true ? Text('${_formatDuration(position)}/${_formatDuration(duration)}',style: TextStyle(color: Colors.white,fontSize: 25),) : Text('Volume: ${(Preferences.preferences!.getDouble('v')!.toDouble()*100).round()}',style: TextStyle(color: Colors.white,fontSize: 25),),) : SizedBox(),),)
              ],
            ),) : Center(child: Column(mainAxisAlignment: MainAxisAlignment.center,children: [FloatingActionButton(onPressed: () => pickVideo(),child: Icon(CupertinoIcons.plus_app,color: Colors.white,),backgroundColor: Colors.white10,),SizedBox(height: 10,),Text('Import Your Favorites Video.'),],),),);
          },
        ),
      ),backgroundColor: Colors.black87,
    ),canRequestFocus: false,);
  }
}
