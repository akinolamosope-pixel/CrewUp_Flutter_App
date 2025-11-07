// lib/screens/employer_profile_screen.dart
// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crew_up/screens/main_tabs_screen.dart';
import 'package:crew_up/models/nigerian_states_and_lga.dart';

class EmployerProfileScreen extends StatefulWidget {
  const EmployerProfileScreen({super.key});

  @override
  State<EmployerProfileScreen> createState() => _EmployerProfileScreenState();
}

class _EmployerProfileScreenState extends State<EmployerProfileScreen> {
  final _form = GlobalKey<FormState>();
  String _enteredCompanyName = '';
  // **[ADDED]** New field for searchable trade/industry
  String _enteredPrimaryTrade = ''; 
  // **[MODIFIED]** Original field now for long description
  String _enteredCompanyDescription = ''; 
  String? _selectedState;
  String? _selectedTown;
  String? _enteredWebsite;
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
        'userType': 'employer',
        'companyName': _enteredCompanyName,
        // **[UPDATED]** Saving both new fields to Firestore
        'PrimaryTrade': _enteredPrimaryTrade,
        'companyDescription': _enteredCompanyDescription,
        'state': _selectedState,
        'town': _selectedTown,
        'website': _enteredWebsite, 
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
        title: const Text('Create Employer Profile'),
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
                    decoration: const InputDecoration(labelText: 'Company Name'),
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your company name.';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      _enteredCompanyName = value!;
                    },
                  ),
                  const SizedBox(height: 12),
                  
                  // **[NEW FIELD: Primary Trade/Industry (Searchable)]**
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Primary Trade/Industry',
                      hintText: 'e.g., Carpentry, Electrical, Plumbing',
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your primary trade or industry.';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      _enteredPrimaryTrade = value ?? '';
                    },
                  ),
                  const SizedBox(height: 12),

                  // **[MODIFIED FIELD: Full Company Description (Long Paragraph)]**
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Full Company Description'),
                    maxLines: 3,
                    keyboardType: TextInputType.multiline,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a detailed company description.';
                      }
                      return null;
                    },
                    onSaved: (value) {
                      _enteredCompanyDescription = value ?? '';
                    },
                  ),

                  // MODIFIED WEBSITE FIELD: Optional, but requires valid format if entered.
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: 'Website (Optional)'), 
                      maxLines: 1,
                    keyboardType: TextInputType.webSearch,
                    autocorrect: false,
                    textCapitalization: TextCapitalization.none,
                    
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return null; 
                      }
                      
                      final lowerValue = value.toLowerCase();
                      if (!lowerValue.contains('.com') && !lowerValue.contains('.ng')) {
                        return 'Website must contain ".com" or ".ng".';
                      }

                      return null;
                    },
                    
                    onSaved: (value) {
                      _enteredWebsite = value?.trim();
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