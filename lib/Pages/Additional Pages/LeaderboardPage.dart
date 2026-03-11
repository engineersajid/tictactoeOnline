import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('🏆 Leaderboard'),
        centerTitle: true,
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .orderBy('totalWins', descending: true)
            .limit(50)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No data found"));
          }

          final users = snapshot.data!.docs;

          return ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            itemCount: users.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final user = users[index].data() as Map<String, dynamic>;
              final rank = index + 1;

              Color cardColor;
              IconData icon;

              switch (rank) {
                case 1:
                  cardColor = Colors.amber.shade100;
                  icon = Icons.emoji_events;
                  break;
                case 2:
                  cardColor = Colors.grey.shade300;
                  icon = Icons.emoji_events;
                  break;
                case 3:
                  cardColor = Colors.brown.shade200;
                  icon = Icons.emoji_events;
                  break;
                default:
                  cardColor = Colors.white;
                  icon = Icons.person;
              }

              return Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                  leading: CircleAvatar(
                    radius: 25,
                    backgroundColor: rank == 1
                        ? Colors.amber
                        : rank == 2
                            ? Colors.grey
                            : rank == 3
                                ? Colors.brown
                                : Colors.deepPurple.shade200,
                    child: Text(
                      '$rank',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  title: Text(
                    user['name'] ?? 'Unknown',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(
                    '🎯 Wins: ${user['totalWins'] ?? 0}   🪙 Coins: ${user['totalCoins'] ?? 0}  \n 📊 Matches: ${user['totalMatches'] ?? 0}',
                    style: const TextStyle(fontSize: 13),
                  ),
                  trailing: Icon(icon, color: Colors.deepPurple),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
