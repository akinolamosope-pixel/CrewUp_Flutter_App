import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:crew_up/widgets/user_image_picker.dart';
import 'package:crew_up/screens/profile_screen.dart';
// Note: You will need to import MainTabsScreen if you want to navigate back to the main app flow
// import 'package:crew_up/screens/main_tabs_screen.dart'; 

class EmployerProfileEditingScreen extends StatefulWidget {
  const EmployerProfileEditingScreen({super.key});

  @override
  State<EmployerProfileEditingScreen> createState() => _EmployerProfileEditingScreenState();
}

class _EmployerProfileEditingScreenState extends State<EmployerProfileEditingScreen> {
  final _currentUser = FirebaseAuth.instance.currentUser!;
  final _formKey = GlobalKey<FormState>();
  
  String? _companyName;
  String? _primaryTrade;
  String? _companyDescription;
  String? _website;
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

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .get();

      final userData = userDoc.data();
      if (userData != null) {
        // Fetch existing data
        setState(() {
          _companyName = userData['companyName'];
          
          // NOTE: We fetch the raw value from the database
          _primaryTrade = userData['primaryTrade']; 
          
          _companyDescription = userData['companyDescription'];
          _website = userData['website'];
          _currentImageUrl = userData['imageUrl'];
        });
      }
    } catch (e) {
      print('Error fetching user profile: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _trySubmit() async {
    final isValid = _formKey.currentState!.validate();
    if (!isValid) {
      return;
    }
    _formKey.currentState!.save();
    
    // Safety check: ensure _primaryTrade is not null before processing
    if (_primaryTrade == null || _primaryTrade!.trim().isEmpty) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Primary Trade/Industry is required for searching.')),
        );
      }
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      String? newImageUrl = _currentImageUrl;
      
      // 1. Handle Image Update (Upload)
      if (_selectedImage != null) {
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('user_images')
            .child('${_currentUser.uid}.jpg');
        
        // This is where Firebase Storage Rules (must be set correctly in console) are checked
        await storageRef.putFile(_selectedImage!);
        newImageUrl = await storageRef.getDownloadURL();
      }

      // 2. Update Firestore Data
      // CRITICAL FIX: Save primaryTrade in lowercase for case-insensitive server-side search.
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .update({
        'companyName': _companyName,
        'primaryTrade': _primaryTrade!.toLowerCase().trim(), // CRUCIAL: Save as lowercase
        'companyDescription': _companyDescription,
        'website': _website,
        'imageUrl': newImageUrl,
        'createdAt': FieldValue.serverTimestamp(), // Added for Explore Screen sorting
      });

      // 3. Navigate back to the Profile Screen
      if (mounted) {
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (ctx) => const ProfileScreen(),
          ),
        );
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        // Display specific Firebase errors (e.g., storage permission denied)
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

    // Determine the initial value for the TextFormField
    // If the fetched value exists, we use it, but show it correctly capitalized in the UI.
    final initialTradeValue = _primaryTrade != null 
        ? _primaryTrade!.isNotEmpty 
            ? _primaryTrade![0].toUpperCase() + _primaryTrade!.substring(1) 
            : ''
        : '';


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
              // User Image Picker (handles the profile picture)
              UserImagePicker(
                initialImageUrl: _currentImageUrl,
                onPickImage: (pickedImage) {
                  _selectedImage = pickedImage;
                },
              ),
              const SizedBox(height: 16),
              
              // Company Name Field
              TextFormField(
                initialValue: _companyName,
                decoration: const InputDecoration(labelText: 'Company Name'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your company\'s name.';
                  }
                  return null;
                },
                onSaved: (value) {
                  _companyName = value;
                },
              ),
              
              // Primary Trade/Industry (CRITICAL FIELD FOR SEARCH)
              TextFormField(
                initialValue: initialTradeValue,
                decoration: const InputDecoration(
                  labelText: 'Primary Trade/Industry',
                  hintText: 'e.g., Carpentry, Electrical, Plumbing',
                ),
                maxLength: 50,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your primary trade or industry.';
                  }
                  return null;
                },
                // CRITICAL: We save the field in its raw state, but will lowercase it in _trySubmit()
                onSaved: (value) {
                  _primaryTrade = value;
                },
              ),

              // Full Company Description
              TextFormField(
                initialValue: _companyDescription,
                decoration: const InputDecoration(labelText: 'Full Company Description'),
                maxLines: 3,
                onSaved: (value) {
                  _companyDescription = value;
                },
              ),
              
              // Website Field
              TextFormField(
                initialValue: _website,
                decoration: const InputDecoration(labelText: 'Website'),
                onSaved: (value) {
                  _website = value;
                },
              ),

              const SizedBox(height: 30),
              
              // Save Button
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