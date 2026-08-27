import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/prediction.dart';
import '../services/classifier.dart';
import '../widgets/result_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Classifier _classifier = Classifier();
  final ImagePicker _picker = ImagePicker();

  bool _modelLoading = true;
  String? _loadError;

  File? _selectedImage;
  bool _inferring = false;
  List<Prediction> _predictions = <Prediction>[];
  String? _inferError;

  @override
  void initState() {
    super.initState();
    _initModel();
  }

  @override
  void dispose() {
    _classifier.close();
    super.dispose();
  }

  Future<void> _initModel() async {
    try {
      await _classifier.loadModel();
      if (!mounted) return;
      setState(() => _modelLoading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _modelLoading = false;
        _loadError = 'Failed to load the model: $e';
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 90,
      );
      if (picked == null) return;

      setState(() {
        _selectedImage = File(picked.path);
        _predictions = <Prediction>[];
        _inferError = null;
      });

      await _runInference();
    } catch (e) {
      if (!mounted) return;
      setState(() => _inferError = 'Could not open the image source: $e');
    }
  }

  Future<void> _runInference() async {
    final File? image = _selectedImage;
    if (image == null || !_classifier.isReady) return;

    setState(() {
      _inferring = true;
      _inferError = null;
    });

    try {
      final List<Prediction> results =
          await _classifier.classifyImageFile(image, topK: 3);
      if (!mounted) return;
      setState(() {
        _predictions = results;
        _inferring = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _inferError = 'Failed to analyze the image: $e';
        _inferring = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crop Disease Detection'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: _modelLoading
            ? const _CenteredMessage(
                icon: Icons.downloading,
                message: 'Loading the detection model...',
                showSpinner: true,
              )
            : _loadError != null
                ? _CenteredMessage(
                    icon: Icons.error_outline,
                    message: _loadError!,
                    color: Colors.red,
                  )
                : _buildContent(context),
      ),
      bottomNavigationBar: (_modelLoading || _loadError != null)
          ? null
          : _buildActionBar(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _ImagePreview(image: _selectedImage),
          const SizedBox(height: 20),
          if (_inferring)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: <Widget>[
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Analyzing leaf...'),
                ],
              ),
            )
          else if (_inferError != null)
            _CenteredMessage(
              icon: Icons.warning_amber_rounded,
              message: _inferError!,
              color: Colors.orange,
            )
          else if (_predictions.isNotEmpty)
            _buildResults(context)
          else if (_selectedImage == null)
            const _EmptyState(),
        ],
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 8, left: 4),
          child: Text(
            'Results',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        for (int i = 0; i < _predictions.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ResultCard(
              prediction: _predictions[i],
              highlight: i == 0,
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Predictions are generated on-device and are advisory only. '
          'Confirm important decisions with an agronomy expert.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildActionBar(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: <Widget>[
            Expanded(
              child: FilledButton.icon(
                onPressed:
                    _inferring ? null : () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Camera'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    _inferring ? null : () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.image});

  final File? image;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: theme.colorScheme.surfaceContainerHighest,
          border: Border.all(color: theme.dividerColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: image == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.eco_outlined,
                    size: 64,
                    color: theme.colorScheme.primary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No image selected',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              )
            : Image.file(image!, fit: BoxFit.cover),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: <Widget>[
          Text(
            'Take or select a photo of a crop leaf',
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'The app supports apple, corn, grape, potato, tomato and many '
            'other crops from the PlantVillage dataset.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.message,
    this.color,
    this.showSpinner = false,
  });

  final IconData icon;
  final String message;
  final Color? color;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 48, color: color ?? theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (showSpinner) ...<Widget>[
              const SizedBox(height: 20),
              const CircularProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }
}

