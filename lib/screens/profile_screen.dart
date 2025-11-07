import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crew_up/screens/employers_profile_editing_screen.dart';
import 'package:crew_up/screens/auth_screen.dart';
import 'package:crew_up/screens/job_seeker_profile_editing_screen.dart'; 

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _firebaseAuth = FirebaseAuth.instance;
  var _isLoading = false;

  void _signOut() async {
    setState(() {
      _isLoading = true;
    });
    
    await _firebaseAuth.signOut();

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (ctx) => const AuthScreen(),
        ),
        (route) => false,
      );
    }
  }

  // Helper function to capitalize the first letter of a string for clean display
  String _capitalize(String? s) {
    if (s == null || s.isEmpty) {
      return 'Not specified';
    }
    // Ensures we only capitalize the first letter, as the saved data is lowercase
    return s[0].toUpperCase() + s.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _firebaseAuth.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots(),
      builder: (ctx, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(child: Text('An error occurred.'));
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text('User data not found. Please log in again.'));
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final userType = userData['userType'] as String?;
        final imageUrl = userData['imageUrl'];

        String displayName = 'No Name';
        
        if (userType == 'employer') {
          displayName = userData['companyName'] ?? 'No Company Name';
        } else if (userType == 'job_seeker') {
          displayName = userData['fullName'] ?? 'No Full Name';
        }

        void navigateToEditProfile() {
          if (userType == 'employer') {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (ctx) => const EmployerProfileEditingScreen(),
              ),
            );
          } else if (userType == 'job_seeker') {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (ctx) => const JobSeekerProfileEditingScreen(), 
              ),
            );
          }
        }


        return Scaffold( 
          appBar: AppBar(
            title: const Text('My Profile'),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: navigateToEditProfile,
              ),
              IconButton(
                onPressed: _isLoading ? null : _signOut,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.exit_to_app,
                      ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 60,
                    backgroundImage: imageUrl != null && imageUrl.isNotEmpty
                        ? NetworkImage(imageUrl)
                        : const AssetImage('assets/images/person.png')
                            as ImageProvider,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  displayName,
                  style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),

                if (userType == 'employer')
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Display Primary Trade (using lowercase key 'primaryTrade')
                      Text(
                        'Primary Trade: ${_capitalize(userData['primaryTrade'])}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      // Display the full description below
                      Text(
                        'Description: ${userData['companyDescription'] ?? 'Not provided'}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      
                      const Divider(height: 30, thickness: 1),
                      Text(
                        'Website',
                        style: Theme.of(context).textTheme.titleLarge!.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.web),
                        title: Text(userData['website'] ?? 'Not provided'),
                      ),
                    ],
                  ),
                
                if (userType == 'job_seeker')
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bio: ${userData['bio'] ?? 'Not provided'}',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),

                      const Divider(height: 30, thickness: 1),

                      // Skills & Interests Section
                      Text(
                        'Skills & Interests',
                        style: Theme.of(context).textTheme.titleLarge!.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      ListTile(
                        leading: const Icon(Icons.lightbulb_outline),
                        title: Text('Skills: ${(userData['skills'] as List?)?.join(', ') ?? 'Not provided'}'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.favorite_border),
                        title: Text('Interests: ${userData['interests'] ?? 'Not provided'}'),
                      ),
                      
                      // Website/Contact Info for Job Seeker
                      const Divider(height: 30, thickness: 1),
                      Text(
                        'Website',
                        style: Theme.of(context).textTheme.titleLarge!.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      ListTile(
                        leading: const Icon(Icons.web),
                        title: Text(userData['website'] ?? 'Not provided'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}