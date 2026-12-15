import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/place.dart';
import '../services/firebase_service.dart';

class CreateEchoScreen extends StatefulWidget {
  const CreateEchoScreen(this.place, {super.key});
  final Place place;
  @override
  State<CreateEchoScreen> createState() => _CreateEchoScreenState();
}

class _CreateEchoScreenState extends State<CreateEchoScreen> {
  final _title = TextEditingController();
  final _text = TextEditingController();
  static const _photosEnabled = bool.fromEnvironment('ECHO_ENABLE_PHOTOS');
  File? _image;
  double? _progress; // null means not uploading

  @override
  void dispose() { _title.dispose(); _text.dispose(); super.dispose(); }

  void _show(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pick() async {
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);
      if (x != null && mounted) setState(() => _image = File(x.path));
    } catch (_) {
      if (mounted) _show('Could not open the gallery.');
    }
  }

  Future<void> _publish() async {
    if (_title.text.trim().isEmpty || _text.text.trim().isEmpty) {
      return _show('Add a title and a story.');
    }
    setState(() => _progress = 0);
    try {
      await FirebaseService.addStory(
          widget.place, _title.text.trim(), _text.text.trim(), _image, (p) {
        if (mounted) setState(() => _progress = p);
      });
      if (!mounted) return;
      _show('Echo published.');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _progress = null);
      _show('Publishing failed. Please try again.');
      debugPrint('$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Echo at ${widget.place.name}')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'), maxLength: 120),
          const SizedBox(height: 12),
          TextField(
              controller: _text,
              maxLines: 5, maxLength: 5000,
              decoration: const InputDecoration(labelText: 'Your memory')),
          if (_photosEnabled) TextButton.icon(
              onPressed: _progress == null ? _pick : null,
              icon: const Icon(Icons.image),
              label: const Text('Choose photo')),
          if (!_photosEnabled) const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('Text echoes are available. Photo uploads are not enabled.')),
          if (_image != null) Image.file(_image!, height: 200),
          if (_progress != null) LinearProgressIndicator(value: _image == null ? null : _progress),
          const SizedBox(height: 12),
          FilledButton(
              onPressed: _progress == null ? _publish : null,
              child: const Text('Publish')),
        ]),
      );
}
