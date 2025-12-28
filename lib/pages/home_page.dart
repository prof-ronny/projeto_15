import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  CameraController? _cameraController;
  XFile? _foto;
  Position? _posicao;

  String _statusCamera = 'Aguardando...';
  String _statusLocal = 'Aguardando...';

  @override
  void initState() {
    super.initState();
    _verificarPermissoes();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _verificarPermissoes() async {
    final cameraStatus = await Permission.camera.request();
    final localStatus = await Permission.locationWhenInUse.request();

    setState(() {
      _statusCamera = cameraStatus.isGranted
          ? 'Câmera: Permitida'
          : 'Câmera: Negada';

      _statusLocal = localStatus.isGranted
          ? 'Localização: Permitida'
          : 'Localização: Negada';
    });

    if (cameraStatus.isGranted) {
      await _iniciarCamera();
    }

    if (localStatus.isGranted) {
      await _obterLocalizacao();
    }
  }

  Future<void> _iniciarCamera() async {
    final cameras = await availableCameras();

    final camera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await controller.initialize();

    setState(() => _cameraController = controller);
  }

  Future<void> _tirarFoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    final imagem = await _cameraController!.takePicture();
    setState(() => _foto = imagem);
  }

  Future<void> _obterLocalizacao() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() => _posicao = pos);
    } catch (_) {
      setState(() => _statusLocal = 'Erro ao obter localização');
    }
  }

  @override
  Widget build(BuildContext context) {
    final temCamera =
        _cameraController != null && _cameraController!.value.isInitialized;

    final temLocal = _posicao != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Mapa, Câmera e Permissões')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(_statusCamera), Text(_statusLocal)],
            ),
          ),

          if (temCamera)
            AspectRatio(
              aspectRatio: _cameraController!.value.aspectRatio,
              child: CameraPreview(_cameraController!),
            )
          else
            const Text('Câmera indisponível'),

          ElevatedButton.icon(
            onPressed: _tirarFoto,
            icon: const Icon(Icons.camera),
            label: const Text('Capturar Foto'),
          ),

          if (_foto != null)
            SizedBox(height: 120, child: Image.file(File(_foto!.path))),

          Expanded(
            child: temLocal
                ? GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: LatLng(_posicao!.latitude, _posicao!.longitude),
                      zoom: 15,
                    ),
                  )
                : const Center(child: Text('Aguardando localização...')),
          ),
        ],
      ),
    );
  }
}
