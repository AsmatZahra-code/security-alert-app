import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key});

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordState {
  final String path;
  final DateTime date;
  _RecordState(this.path, this.date);
}

class _RecordScreenState extends ConsumerState<RecordScreen> {
  late AudioRecorder audioRecorder;
  late AudioPlayer audioPlayer;
  bool isRecording = false;
  bool isPlaying = false;
  String? currentAudioPath;
  Timer? _timer;
  int _recordDuration = 0;
  List<_RecordState> _savedRecordings = [];

  @override
  void initState() {
    super.initState();
    audioRecorder = AudioRecorder();
    audioPlayer = AudioPlayer();
    _loadRecordings();
    
    audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          isPlaying = state == PlayerState.playing;
        });
      }
    });
  }

  Future<void> _loadRecordings() async {
    final directory = await getApplicationDocumentsDirectory();
    final List<FileSystemEntity> files = directory.listSync();
    final List<_RecordState> records = [];
    
    for (var file in files) {
      if (file.path.endsWith('.m4a')) {
        records.add(_RecordState(file.path, file.statSync().modified));
      }
    }
    
    records.sort((a, b) => b.date.compareTo(a.date));
    setState(() {
      _savedRecordings = records;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    audioRecorder.dispose();
    audioPlayer.dispose();
    super.dispose();
  }

  Future<void> startRecording() async {
    try {
      if (await Permission.microphone.request().isGranted) {
        final directory = await getApplicationDocumentsDirectory();
        final String filePath = '${directory.path}/Recording_${DateTime.now().millisecondsSinceEpoch}.m4a';

        const config = RecordConfig();
        await audioRecorder.start(config, path: filePath);

        setState(() {
          isRecording = true;
          _recordDuration = 0;
          currentAudioPath = filePath;
        });

        _startTimer();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Please allow microphone access in settings")),
          );
        }
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Future<void> stopRecording() async {
    try {
      await audioRecorder.stop();
      _timer?.cancel();
      setState(() => isRecording = false);
      _loadRecordings();
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  Future<void> playRecording(String path) async {
    try {
      if (isPlaying && currentAudioPath == path) {
        await audioPlayer.stop();
      } else {
        currentAudioPath = path;
        await audioPlayer.play(DeviceFileSource(path));
      }
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      setState(() => _recordDuration++);
    });
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Incident Recorder", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Recording Circle
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isRecording ? Colors.red.withOpacity(0.1) : const Color(0xFFD20451).withOpacity(0.05),
                    ),
                    child: Icon(
                      isRecording ? Icons.mic : Icons.mic_none,
                      size: 70,
                      color: isRecording ? Colors.red : const Color(0xFFD20451),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isRecording ? _formatDuration(_recordDuration) : "Ready to Record",
                    style: TextStyle(fontSize: isRecording ? 40 : 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isRecording ? "Recording..." : "Your voice can be used as evidence",
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 30),
            
            // Record Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: isRecording ? stopRecording : startRecording,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isRecording ? Colors.black : const Color(0xFFD20451),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: Text(
                    isRecording ? "STOP" : "START RECORDING",
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),
            
            // History Header
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text("Your Recordings", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            
            // Recordings List
            Expanded(
              child: _savedRecordings.isEmpty
                  ? Center(child: Text("No recordings yet", style: TextStyle(color: Colors.grey[400])))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _savedRecordings.length,
                      itemBuilder: (context, index) {
                        final record = _savedRecordings[index];
                        final isThisPlaying = isPlaying && currentAudioPath == record.path;
                        
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[200]!),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isThisPlaying ? Colors.green : Colors.grey[200],
                              child: Icon(
                                isThisPlaying ? Icons.stop : Icons.play_arrow,
                                color: isThisPlaying ? Colors.white : Colors.black,
                              ),
                            ),
                            title: const Text("Incident Evidence", style: TextStyle(fontWeight: FontWeight.w500)),
                            subtitle: Text("Saved on your phone • ${record.date.day}/${record.date.month}"),
                            onTap: () => playRecording(record.path),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () {
                                File(record.path).deleteSync();
                                _loadRecordings();
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
