import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:crew_up/widgets/user_image_picker.dart';
import 'package:crew_up/screens/profile_screen.dart';

class JobSeekerProfileEditingScreen extends StatefulWidget {
  const JobSeekerProfileEditingScreen({super.key});

  @override
  State<JobSeekerProfileEditingScreen> createState() => _JobSeekerProfileEditingScreenState();
}

class _JobSeekerProfileEditingScreenState extends State<JobSeekerProfileEditingScreen> {
  final _currentUser = FirebaseAuth.instance.currentUser!;
  final _formKey = GlobalKey<FormState>();
  
  String? _fullName;
  String? _bio;
  String? _skills;
  String? _interests;
  String? _currentImageUrl;
  File? _selectedImage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchCurrentUserProfile();
  }

  void _fetchCurrentUserProfile() async {
    setState(() {
      _isLoading = true;
    });
    
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUser.uid)
        .get();

    final userData = userDoc.data();
    if (userData != null) {
      // Pre-populate state variables with current data
      setState(() {
        _fullName = userData['fullName'];
        _bio = userData['bio'];
        _skills = userData['skills'];
        _interests = userData['interests']; 
        _currentImageUrl = userData['imageUrl'];
      });
    }

    setState(() {
      _isLoading = false;
    });
  }

  void _trySubmit() async {
    final isValid = _formKey.currentState!.validate();
    if (!isValid) {
      return;
    }
    _formKey.currentState!.save();
    setState(() {
      _isLoading = true;
    });

    try {
      String? newImageUrl = _currentImageUrl;
      
      // 1. Handle Image Update
      if (_selectedImage != null) {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('user_images')
            .child('${_currentUser.uid}.jpg');

        await storageRef.putFile(_selectedImage!);
        newImageUrl = await storageRef.getDownloadURL();
      }

      // 2. Update Firestore Data
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .update({
        'fullName': _fullName,
        'bio': _bio,
        'skills': _skills,
        'interests': _interests,
        'imageUrl': newImageUrl,
      });

      // 3. Navigate back to the Profile Screen
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (ctx) => const ProfileScreen(),
          ),
        );
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update profile: ${e.message}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Profile')),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit My Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              UserImagePicker(
                initialImageUrl: _currentImageUrl,
                onPickImage: (pickedImage) {
                  _selectedImage = pickedImage;
                },
              ),
              const SizedBox(height: 16),
              
              TextFormField(
                initialValue: _fullName,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your full name.';
                  }
                  return null;
                },
                onSaved: (value) {
                  _fullName = value;
                },
              ),
              
              TextFormField(
                initialValue: _bio,
                decoration: const InputDecoration(labelText: 'Bio'),
                maxLines: 3,
                onSaved: (value) {
                  _bio = value;
                },
              ),
              
              TextFormField(
                initialValue: _skills,
                decoration: const InputDecoration(labelText: 'Skills'),
                onSaved: (value) {
                  _skills = value;
                },
              ),
              
              TextFormField(
                initialValue: _interests,
                decoration: const InputDecoration(labelText: 'Interests'),
                onSaved: (value) {
                  _interests = value;
                },
              ),
              
              const SizedBox(height: 30),
              
              ElevatedButton(
                onPressed: _isLoading ? null : _trySubmit,
                child: _isLoading 
                    ? const SizedBox(
                        height: 20, 
                        width: 20, 
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                      )
                    : const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}