import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

/// Owned by one camera route. Only a fully initialized camera is exposed.
class CameraControllerX extends GetxController with WidgetsBindingObserver {
  CameraController? camera;
  final error = Rxn<String>();
  final ready = false.obs;
  List<CameraDescription> cameras = [];
  bool _busy = false;
  bool _paused = false;
  int _revision = 0;
  Future<void> _pending = Future.value();

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    open();
  }

  Future<bool> requestCameraPermission() async =>
      (await Permission.camera.request()).isGranted;

  Future<List<CameraDescription>> discover() => availableCameras();

  Future<void> open([int index = 0]) {
    final revision = ++_revision;
    ready.value = false;
    error.value = null;
    return _pending = _pending.then((_) async {
      CameraController? candidate;
      try {
        await _release();
        if (revision != _revision) return;
        final granted = await requestCameraPermission();
        if (revision != _revision) return;
        if (!granted) {
          error.value = 'Camera access denied. Allow access in Settings.';
          return;
        }
        cameras = await discover();
        if (revision != _revision) return;
        if (cameras.isEmpty) {
          error.value = 'No camera available.';
          return;
        }
        candidate = CameraController(
            cameras[index % cameras.length], ResolutionPreset.high,
            enableAudio: false);
        await candidate.initialize();
        if (revision != _revision) return;
        camera = candidate;
        candidate = null;
        ready.value = true;
      } catch (_) {
        if (revision == _revision) error.value = 'Could not open camera.';
      } finally {
        await _disposeCamera(candidate);
      }
    });
  }

  Future<void> _disposeCamera(CameraController? device) async {
    try {
      await device?.dispose();
    } catch (e) {
      debugPrint('Error closing camera: $e');
    }
  }

  Future<void> _release() {
    final device = camera;
    camera = null;
    return _disposeCamera(device);
  }

  void switchCamera() {
    if (_busy || !ready.value || cameras.length < 2) return;
    open(cameras.indexOf(camera!.description) + 1);
  }

  Future<void> captureImage(BuildContext context) async {
    if (_busy || !ready.value) return;
    _busy = true;
    final revision = _revision;
    try {
      final file = await camera!.takePicture();
      if (revision != _revision) return;
      final saved = await GallerySaver.saveImage(file.path);
      if (!context.mounted || revision != _revision) return;
      if (saved != true) throw StateError('Save failed');
      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (context.mounted && revision == _revision) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not save photo.')));
      }
    } finally {
      _busy = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !_paused) {
      _paused = true;
      _revision++;
      ready.value = false;
      _pending = _pending.then((_) => _release());
    } else if (state == AppLifecycleState.resumed && _paused) {
      _paused = false;
      open();
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _revision++;
    _pending = _pending.then((_) => _release());
    super.onClose();
  }
}
