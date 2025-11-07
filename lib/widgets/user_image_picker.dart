import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class UserImagePicker extends StatefulWidget {
  const UserImagePicker({
    super.key, 
    required this.onPickImage,
    this.initialImageUrl,
  });

  final void Function(File pickedImage) onPickImage;
  final String? initialImageUrl;

  @override
  State<UserImagePicker> createState() => _UserImagePickerState();
}

class _UserImagePickerState extends State<UserImagePicker> {
  File? _pickedImageFile;

  void _pickImage() async {
    final pickedImage = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
      maxWidth: 150,
    );

    if (pickedImage == null) {
      return;
    }
    setState(() {
      _pickedImageFile = File(pickedImage.path);
    });

    widget.onPickImage(_pickedImageFile!);
  }

  // Helper method to determine which image to display
  ImageProvider? _getImageProvider() {
    // 1. If a new image was just picked, show the FileImage
    if (_pickedImageFile != null) {
      return FileImage(_pickedImageFile!);
    }
    
    // 2. If no new image was picked, but an existing URL is provided, show the NetworkImage
    if (widget.initialImageUrl != null && widget.initialImageUrl!.isNotEmpty) {
      return NetworkImage(widget.initialImageUrl!);
    }
    
    // 3. Otherwise, show nothing (or a default asset if you have one)
    return null;
  }

  @override
  Widget build(BuildContext context) {
    // Determine the current image provider
    final imageProvider = _getImageProvider();
    
    return Column(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: Colors.grey,
          // MODIFIED: Use the determined imageProvider
          backgroundImage: imageProvider,
          child: imageProvider == null
              ? const Icon(
                  Icons.person,
                  size: 40,
                  color: Colors.white,
                )
              : null,
        ),
        TextButton.icon(
          onPressed: _pickImage,
          icon: const Icon(Icons.image),
          label: Text(
            // Change button text based on whether an image is already showing
            imageProvider != null ? 'Change Profile Picture' : 'Add Profile Picture',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}