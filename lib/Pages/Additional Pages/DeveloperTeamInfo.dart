import 'package:flutter/material.dart';

class DeveloperTeamInfo extends StatelessWidget {
  const DeveloperTeamInfo({super.key});

  @override
  Widget build(BuildContext context) {
    final teamMembers = [
      {
        'name': 'Md. Sajedur Rahman (Sajid)',
        'role': 'Team Leader, Full-stack Developer',
        'tasks': 'Coordination, Game Logic, UI & Frontend',
        'image': 'assets/images/developersajid.jpg',
      },
      {
        'name': 'Zihadul Hossen Zihad',
        'role': 'Co-Leader & Support Developer',
        'tasks': 'Planning Support, Backend Help',
        'image': 'assets/images/zihad.jpg',
      },
      {
        'name': 'Jahid',
        'role': 'Backend Developer',
        'tasks': 'Auth System, Game Logic',
        'image': 'assets/images/jahid.jpg',
      },
      {
        'name': 'Ateia Mymuna Tonny',
        'role': 'UI/UX Designer & QA Tester',
        'tasks': 'Figma Design, Testing & Bug Report',
        'image': 'assets/images/tonny.jpg',
      },
      {
        'name': 'Altaf Mahmud',
        'role': 'Frontend Developer',
        'tasks': 'UI Components, Screen Setup',
        'image': 'assets/images/altaf.jpg',
      },
    ];

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Gradient Header with Team Name
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 40),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.deepPurple, Colors.deepPurpleAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: const [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage:
                        AssetImage('assets/images/deepthinker.png'),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'DeepThinker',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Innovative minds crafting digital solutions',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),

            // Team Members Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Team Members',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...teamMembers.map((member) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.deepPurple.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.deepPurple.shade100),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundImage: AssetImage(member['image']!),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  member['name']!,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  member['role']!,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.deepPurple,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  member['tasks']!,
                                  style: const TextStyle(fontSize: 13.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),

            // About Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'About the Team',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'DeepThinker is a passionate team of developers committed to crafting quality mobile applications. '
                    'We believe in combining technical expertise with creativity, delivering clean UI, powerful backend, and intuitive UX. '
                    'Our team brings together skills in Flutter, backend systems, design, and QA to build real-time, scalable, and user-friendly solutions. '
                    'This multiplayer Tic Tac Toe app is a glimpse into our collaborative spirit and deep thinking.',
                    textAlign: TextAlign.justify,
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.6,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
