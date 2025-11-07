import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crew_up/screens/private_chat_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _currentUser = FirebaseAuth.instance.currentUser!;
  final _searchController = TextEditingController();
  
  String _searchQuery = '';
  Future<String?>? _currentUserTypeFuture;
  
  // State for Categorized Filtering
  String? _selectedCategory; 

  // List of primary trades/skills relevant to the Nigerian context, including Agriculture
  final List<String> _categories = [
    'General Contractor', 
    'Plumbing', 
    'Electrical', 
    'Carpentry', 
    'Welding',
    'Tiling', 
    'Painting', 
    'Auto Mechanic', 
    'Tailoring/Fashion',
    'ICT/Web Design',
    'HVAC/Refrigeration', 
    'Catering/Events',
    'Hair Stylist/Barber',
    'Photography/Video',
    'Masonry/Block Laying',
    'Generator Repair',
    'Roofing',
    'Farming (Crop)',
    'Poultry Farming',
    'Fishery/Aquaculture',
    'Agri-Processing',
    'Farm Equipment Repair',
  ];

  @override
  void initState() {
    super.initState();
    _currentUserTypeFuture = _getCurrentUserType();
    
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim();
        // Reset category filter when user starts typing a custom search
        _selectedCategory = null; 
      });
    });
  }

  // Fetches the current user's type from Firestore
  Future<String?> _getCurrentUserType() async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .get();
      return userDoc.data()?['userType'] as String?;
    } catch (e) {
      print('Error fetching user type: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Helper method to create the server-side query
  Query? _buildQuery(String? currentUserType, String searchQuery, String? selectedCategory) {
    if (currentUserType == null) {
      return null;
    }
    
    Query baseQuery;
    String searchField; 
    String targetUserType;

    // 1. Determine the target user type and search field
    if (currentUserType == 'job_seeker') {
      targetUserType = 'employer';
      searchField = 'primaryTrade'; 
    } else if (currentUserType == 'employer') {
      targetUserType = 'job_seeker';
      searchField = 'skills';
    } else {
      return null;
    }

    // Start with the basic filter (target user type)
    baseQuery = FirebaseFirestore.instance
        .collection('users')
        .where('userType', isEqualTo: targetUserType);

    // 2. Apply filtering based on active search or category chip
    if (searchQuery.isNotEmpty) {
      // Text Search: Requires data to be saved in lowercase for effective searching
      final lowerSearchQuery = searchQuery.toLowerCase();
      return baseQuery
          .where(searchField, isGreaterThanOrEqualTo: lowerSearchQuery)
          .where(searchField, isLessThanOrEqualTo: '$lowerSearchQuery\uf8ff');
          
    } else if (selectedCategory != null) {
      // Category Chip Filter: Requires data to be saved in lowercase
      final lowerCategory = selectedCategory.toLowerCase();
      
      // If the target is Job Seeker (searchField='skills'), use arrayContains:
      if (searchField == 'skills') {
        return baseQuery.where(searchField, arrayContains: lowerCategory); 
      }
      
      // If the target is Employer (searchField='primaryTrade'), use isEqualTo:
      return baseQuery.where(searchField, isEqualTo: lowerCategory);
    }
    
    // 3. Default Browse Mode: No filter/search, sort by newest users first
    return baseQuery.orderBy('createdAt', descending: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore Users'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search by name, trade, or skill...',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.search),
              ),
            ),
          ),
          
          // --- Category Chip Bar for Easy Discovery ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Wrap(
                spacing: 8.0,
                children: _categories.map((category) {
                  return ChoiceChip(
                    label: Text(category),
                    selected: _selectedCategory == category,
                    onSelected: (selected) {
                      setState(() {
                        // Clear text search when a chip is selected
                        _searchController.clear(); 
                        _selectedCategory = selected ? category : null;
                      });
                    },
                  );
                }).toList(),
              ),
            ),
          ),
          
          const Divider(height: 1, indent: 16, endIndent: 16),

          Expanded(
            child: FutureBuilder<String?>(
              future: _currentUserTypeFuture,
              builder: (ctx, userTypeSnapshot) {
                if (userTypeSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final currentUserType = userTypeSnapshot.data;
                final currentQuery = _buildQuery(currentUserType, _searchQuery, _selectedCategory);

                if (currentUserType == null || currentQuery == null) {
                  return const Center(child: Text('Error: Unable to determine user type or base query.'));
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: currentQuery.snapshots(),
                  builder: (ctx, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      String message;
                      if (_searchQuery.isNotEmpty) {
                        message = 'No matching users found for "$_searchQuery"';
                      } else if (_selectedCategory != null) {
                         message = 'No users found in the category "$_selectedCategory"';
                      } else {
                         message = 'No users to display.';
                      }
                      return Center(child: Text(message));
                    }

                    final users = snapshot.data!.docs;

                    return ListView.builder(
                      itemCount: users.length,
                      itemBuilder: (ctx, index) {
                        final userData = users[index].data() as Map<String, dynamic>;
                        
                        final userName = userData['fullName'] ?? userData['companyName'] ?? 'Unnamed User';
                        final userImage = userData['imageUrl'];

                        // Determine subtitle based on specialized field
                        String subtitleText = userData['userType'] == 'job_seeker' 
                            ? (userData['skills']?.join(', ') ?? 'Job Seeker') 
                            : (userData['primaryTrade'] ?? 'Employer');

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: userImage != null
                                ? NetworkImage(userImage)
                                : const AssetImage('assets/images/person.png')
                                    as ImageProvider,
                          ),
                          title: Text(userName),
                          subtitle: Text(subtitleText), 
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (ctx) => PrivateChatScreen(
                                  otherUserId: users[index].id,
                                  otherUserName: userName,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}