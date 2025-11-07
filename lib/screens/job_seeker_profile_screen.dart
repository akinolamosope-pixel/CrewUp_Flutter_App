// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crew_up/screens/main_tabs_screen.dart';
import 'package:crew_up/models/nigerian_states_and_lga.dart';

class JobSeekerProfileScreen extends StatefulWidget {
  const JobSeekerProfileScreen({super.key});

  @override
  State<JobSeekerProfileScreen> createState() => _JobSeekerProfileScreenState();
}

class _JobSeekerProfileScreenState extends State<JobSeekerProfileScreen> {
  final _form = GlobalKey<FormState>();
  String _enteredFullName = '';
  String _enteredBio = '';
  String? _selectedState;
  String? _selectedTown;
  List<String> _towns = [];

  void _saveProfile() async {
    final isValid = _form.currentState!.validate();
    if (!isValid) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please complete the form to save your profile.'),
          ),
        );
      }
      return;
    }
    _form.currentState!.save();

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'userType': 'job_seeker',
        'fullName': _enteredFullName,
        'bio': _enteredBio,
        'state': _selectedState,
        'town': _selectedTown,
        'isProfileCompleted': true,
      }, SetOptions(merge: true));

      if (context.mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (ctx) => const MainTabsScreen(),
          ),
        );
      }
    } on FirebaseException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Failed to save profile.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Job Seeker Profile'),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your full name.';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      _enteredFullName = value!;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Bio (e.g., "Experienced plumber, certified electrician")'),
                    maxLines: 3,
                    keyboardType: TextInputType.multiline,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a brief bio.';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      _enteredBio = value ?? '';
                    },
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: 'State'),
                    initialValue: _selectedState,
                    items: nigerianStatesAndLGA.keys.map((String state) {
                      return DropdownMenuItem<String>(
                        value: state,
                        child: Text(state),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedState = value;
                        _towns = nigerianStatesAndLGA[_selectedState] ?? [];
                        _selectedTown = null;
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Please select your state.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(labelText: 'Town (LGA)'),
                    initialValue: _selectedTown,
                    items: _towns.map((String town) {
                      return DropdownMenuItem<String>(
                        value: town,
                        child: Text(town),
                      );
                    }).toList(),
                    onChanged: (_selectedState != null) ? (value) {
                      setState(() {
                        _selectedTown = value;
                      });
                    } : null,
                    validator: (value) {
                      if (value == null) {
                        return 'Please select your town.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _saveProfile,
                    child: const Text('Save Profile'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}