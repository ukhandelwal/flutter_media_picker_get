import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/camera_controller_x.dart';

/// A screen that provides a camera interface for capturing new media.
class CameraScreenNew extends StatefulWidget {
  const CameraScreenNew({super.key});

  @override
  State<CameraScreenNew> createState() => _CameraScreenNewState();
}

class _CameraScreenNewState extends State<CameraScreenNew> {
  final CameraControllerX controller = CameraControllerX()..onStart();

  @override
  void dispose() {
    controller.onDelete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => controller.ready.value
        ? Scaffold(
            backgroundColor: Colors.black,
            extendBodyBehindAppBar: true,
            appBar: AppBar(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white),
            body: Center(child: CameraPreview(controller.camera!)),
            bottomNavigationBar: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: Row(children: [
                const Spacer(),
                const SizedBox(width: 48),
                const Spacer(),
                Semantics(
                  button: true,
                  label: 'Take photo',
                  child: Tooltip(
                    message: 'Take photo',
                    excludeFromSemantics: true,
                    child: Material(
                      shape: const CircleBorder(
                          side: BorderSide(color: Colors.white, width: 2)),
                      color: Colors.transparent,
                      child: InkResponse(
                        customBorder: const CircleBorder(),
                        onTap: () => controller.captureImage(context),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: CircleAvatar(
                              radius: 28, backgroundColor: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                if (controller.cameras.length > 1)
                  SizedBox(
                    width: 48,
                    child: IconButton.filled(
                      tooltip: 'Switch camera',
                      onPressed: controller.switchCamera,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFF252527),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.flip_camera_android_rounded),
                    ),
                  )
                else
                  const SizedBox(width: 48),
                const Spacer(),
              ]),
            ),
          )
        : Scaffold(
            appBar: AppBar(title: const Text('Camera')),
            body: Center(
              child: controller.error.value == null
                  ? const CircularProgressIndicator()
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(controller.error.value!),
                      TextButton(
                          onPressed: () => controller.open(),
                          child: const Text('Retry')),
                      TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Back to gallery')),
                    ]),
            )));
  }
}
