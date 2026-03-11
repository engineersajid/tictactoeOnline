// FILE: MultiPlayerController.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:confetti/confetti.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:tictactoeonlineplay/Models/UserModel.dart';
import 'package:tictactoeonlineplay/Pages/HomePage/HomePage.dart';
import '../Models/RoomModel.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tictactoeonlineplay/Configs/AssetsPath.dart';
import 'package:audioplayers/audioplayers.dart';

class MultiPlayerController extends GetxController {
  final db = FirebaseFirestore.instance;
  RxBool isXtime = true.obs;
  RxMap<String, bool> hasShownDialog = <String, bool>{}.obs;
  ConfettiController confettiController =
      ConfettiController(duration: Duration(seconds: 2));

  StreamSubscription<DocumentSnapshot>? playAgainListener;
  StreamSubscription<DocumentSnapshot>? roomListener;
  Timer? autoExitTimer;
  final AudioPlayer audioPlayer = AudioPlayer();
  bool hasPlayedSound = false;

  // **Dialog context tracker for dismissing dialog**
  BuildContext? _currentDialogContext;

  // <---- ADD THIS METHOD ---->
  @override
  void onInit() {
    super.onInit();

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null && !Get.isRegistered<UserModel>()) {
      db.collection('users').doc(currentUser.uid).get().then((doc) {
        if (doc.exists) {
          final userModel = UserModel.fromJson(doc.data()!);
          Get.put<UserModel>(userModel);
        }
      });
    }
  }
  // <---- END ADD ---->

  @override
  void onClose() {
    confettiController.dispose();
    playAgainListener?.cancel();
    roomListener?.cancel();
    autoExitTimer?.cancel();
    audioPlayer.dispose();
    super.onClose();
  }

  Stream<RoomModel> getRoomDetails(String roomId) {
    return db.collection('rooms').doc(roomId).snapshots().map((event) {
      final data = event.data();
      if (data == null) throw Exception('Room data not found');
      return RoomModel.fromJson(data);
    });
  }

  void listenMatchStatus(String roomId, String currentPlayerId) {
    roomListener?.cancel();
    roomListener =
        db.collection('rooms').doc(roomId).snapshots().listen((doc) async {
      if (!doc.exists) return;

      final data = RoomModel.fromJson(doc.data()!);

      if (data.matchEnded == true && hasShownDialog[roomId] != true) {
        hasShownDialog[roomId] = true;
        hasPlayedSound = false;

        await Future.delayed(Duration(milliseconds: 300));

        if (data.winner == "draw") {
          if (!hasPlayedSound) {
            await playSound('draw');
            hasPlayedSound = true;
          }
          _showResultDialog(
              title: "Match Draw",
              subtitle: "You both played well!",
              roomData: data);
        } else {
          String winnerSymbol = data.winner!;
          bool isPlayerWinner =
              (winnerSymbol == "X" && data.player1?.id == currentPlayerId) ||
                  (winnerSymbol == "O" && data.player2?.id == currentPlayerId);

          if (isPlayerWinner) {
            confettiController.play();
            if (!hasPlayedSound) {
              await playSound('win');
              hasPlayedSound = true;
            }
            _showResultDialog(
                title: "Congratulations!",
                subtitle: "$winnerSymbol won the match",
                roomData: data,
                showCrown: true,
                isWinner: true);
          } else {
            if (!hasPlayedSound) {
              await playSound('lose');
              hasPlayedSound = true;
            }
            _showResultDialog(
                title: "Oops!",
                subtitle: "$winnerSymbol won the match",
                roomData: data,
                isWinner: false);
          }
        }
      }

      // *** when new match start (matchEnded false), then dialog show ***
      if (data.matchEnded == false && hasShownDialog[roomId] == true) {
        hasShownDialog[roomId] = false;
        hasPlayedSound = false;

        if (_currentDialogContext != null) {
          Navigator.of(_currentDialogContext!).pop();
          _currentDialogContext = null;
        }
      }
    });
  }

  Future<void> playSound(String type) async {
    try {
      String path = '';
      switch (type) {
        case 'win':
          path = 'assets/sounds/win.mp3';
          break;
        case 'lose':
          path = 'assets/sounds/lose.mp3';
          break;
        case 'draw':
          path = 'assets/sounds/draw.mp3';
          break;
      }
      if (path.isNotEmpty) {
        await audioPlayer.play(AssetSource(path));
      }
    } catch (e) {
      print('Error playing sound: $e');
    }
  }

  Future<void> updateData(String roomId, List<String> gameValue, int index,
      RoomModel roomData, String currentPlayerId) async {
    List<String> oldValue = List.from(gameValue);
    bool isXturn = roomData.isXturn ?? true;

    if ((isXturn && roomData.player1?.id != currentPlayerId) ||
        (!isXturn && roomData.player2?.id != currentPlayerId)) {
      Get.snackbar('Wait!', 'It\'s not your turn!',
          snackPosition: SnackPosition.TOP);
      return;
    }

    if (oldValue[index].isEmpty && !(roomData.matchEnded ?? false)) {
      oldValue[index] = isXturn ? "X" : "O";
      await db.collection("rooms").doc(roomId).update({
        "gameValue": oldValue,
        "isXturn": !isXturn,
      });
      await checkWinner(oldValue, roomData);
    } else {
      Get.snackbar('Invalid Move', 'This cell is already occupied!',
          snackPosition: SnackPosition.TOP);
    }
  }

  Future<void> checkWinner(List<String> playValue, RoomModel roomData) async {
    String? winner;
    List<List<int>> winningPositions = [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ];

    for (var positions in winningPositions) {
      if (playValue[positions[0]] == playValue[positions[1]] &&
          playValue[positions[0]] == playValue[positions[2]] &&
          playValue[positions[0]].isNotEmpty) {
        winner = playValue[positions[0]];
        break;
      }
    }

    if (winner != null) {
      await db.collection("rooms").doc(roomData.id).update({
        "winner": winner,
        "matchEnded": true,
      });
      await updateStats(winner, winner == 'X' ? 'O' : 'X', roomData);
    } else if (!playValue.contains('')) {
      await db.collection("rooms").doc(roomData.id).update({
        "winner": "draw",
        "matchEnded": true,
      });
      await updateDraw(roomData);
    }
  }

  void _showResultDialog({
    required String title,
    required String subtitle,
    required RoomModel roomData,
    bool showCrown = false,
    bool isWinner = false,
  }) {
    startAutoExitTimer();

    // Dialog context show
    showDialog(
      context: Get.overlayContext!,
      barrierDismissible: false,
      builder: (context) {
        _currentDialogContext = context;
        return PlayAgainDialog(
          title: title,
          subtitle: subtitle,
          roomData: roomData,
          showCrown: showCrown,
          isWinner: isWinner,
          controller: this,
        );
      },
    );
  }

  Future<void> handlePlayAgain(RoomModel roomData,
      {required bool isPlayer1}) async {
    final user = Get.find<UserModel>();
    if (int.parse(user.totalCoins ?? '0') < 10) {
      Get.snackbar("Not enough coins", "You need at least 10 coins to play",
          snackPosition: SnackPosition.TOP);
      return;
    }

    String roomId = roomData.id!;
    String playAgainField = isPlayer1 ? "playAgainPlayer1" : "playAgainPlayer2";

    await db.collection("rooms").doc(roomId).update({
      playAgainField: true,
    });

    Get.snackbar('Waiting', 'Waiting for opponent...',
        snackPosition: SnackPosition.TOP);

    // existing listener close
    playAgainListener?.cancel();
    playAgainListener = db.collection("rooms").doc(roomId).snapshots().listen(
      (doc) async {
        if (!doc.exists) return;
        RoomModel updatedRoom = RoomModel.fromJson(doc.data()!);

        // both player wants to play again
        if ((updatedRoom.playAgainPlayer1 ?? false) &&
            (updatedRoom.playAgainPlayer2 ?? false)) {
          await updateCoinsForReplay(updatedRoom);

          await db.collection("rooms").doc(roomId).update({
            "gameValue": List.filled(9, ''),
            "isXturn": true,
            "matchEnded": false,
            "winner": null,
            "playAgainPlayer1": false,
            "playAgainPlayer2": false,
          });

          // dialog state reset + dialog বন্ধ
          hasShownDialog[roomId] = false;
          hasPlayedSound = false;

          playAgainListener?.cancel();
          autoExitTimer?.cancel();

          if (_currentDialogContext != null) {
            Navigator.of(_currentDialogContext!).pop();
            _currentDialogContext = null;
          }
        }

// When the opponent cancels (for example, playAgainPlayer2 is false) and I have playAgainPlayer1 as true, then close the dialog and show a snackbar.
        final isPlayer1Local = roomData.player1?.id == user.id;
        String opponentPlayAgainField =
            isPlayer1Local ? "playAgainPlayer2" : "playAgainPlayer1";

        if (updatedRoom.toJson()[opponentPlayAgainField] == false &&
            updatedRoom.toJson()[playAgainField] == true) {
          Get.snackbar(
              "Opponent declined", "Opponent did not want to play again.",
              snackPosition: SnackPosition.TOP);

          playAgainListener?.cancel();

          if (_currentDialogContext != null) {
            Navigator.of(_currentDialogContext!).pop();
            _currentDialogContext = null;
          }
        }
      },
    );

    // Timeout auto cancel after 15 seconds
    autoExitTimer?.cancel();
    autoExitTimer = Timer(Duration(seconds: 15), () async {
      await db.collection("rooms").doc(roomId).update({
        playAgainField: false,
      });
      Get.snackbar("Timeout", "Opponent did not respond in time.",
          snackPosition: SnackPosition.TOP);

      playAgainListener?.cancel();

      if (_currentDialogContext != null) {
        Navigator.of(_currentDialogContext!).pop();
        _currentDialogContext = null;
      }
    });
  }

  Future<void> updateCoinsForReplay(RoomModel room) async {
    final p1 = room.player1!;
    final p2 = room.player2!;

    p1.totalCoins = (int.parse(p1.totalCoins ?? '0') - 10).toString();
    p2.totalCoins = (int.parse(p2.totalCoins ?? '0') - 10).toString();

    await db.collection("users").doc(p1.id).update({
      "totalCoins": p1.totalCoins,
    });
    await db.collection("users").doc(p2.id).update({
      "totalCoins": p2.totalCoins,
    });
  }

  void startAutoExitTimer() {
    autoExitTimer?.cancel();
    autoExitTimer = Timer(Duration(seconds: 30), () {
      Get.offAllNamed('/home');
    });
  }

  // Match after end ->  win/lose/draw update
  Future<void> updateStats(
      String winner, String loser, RoomModel roomData) async {
    UserModel player1 = roomData.player1!;
    UserModel player2 = roomData.player2!;
    bool winnerIsPlayer1 = (winner == 'X');

    UserModel updatedWinner = winnerIsPlayer1 ? player1 : player2;
    UserModel updatedLoser = winnerIsPlayer1 ? player2 : player1;

    // Winner updates
    updatedWinner.totalWins =
        (int.parse(updatedWinner.totalWins ?? '0') + 1).toString();
    updatedWinner.totalCoins =
        (int.parse(updatedWinner.totalCoins ?? '0') + 10).toString();
    updatedWinner.totalMatches =
        (int.parse(updatedWinner.totalMatches ?? '0') + 1).toString();

    // Loser updates
    updatedLoser.totalLosses =
        (int.parse(updatedLoser.totalLosses ?? '0') + 1).toString();
    updatedLoser.totalCoins =
        (int.parse(updatedLoser.totalCoins ?? '0') - 10).toString();
    updatedLoser.totalMatches =
        (int.parse(updatedLoser.totalMatches ?? '0') + 1).toString();

    // Update inside the room document (nested player data)
    await db.collection("rooms").doc(roomData.id).update({
      "player1":
          winnerIsPlayer1 ? updatedWinner.toJson() : updatedLoser.toJson(),
      "player2":
          winnerIsPlayer1 ? updatedLoser.toJson() : updatedWinner.toJson(),
    });

    // Update in users collection
    await db.collection("users").doc(updatedWinner.id).update({
      "totalWins": updatedWinner.totalWins,
      "totalCoins": updatedWinner.totalCoins,
      "totalMatches": updatedWinner.totalMatches,
    });

    await db.collection("users").doc(updatedLoser.id).update({
      "totalLosses": updatedLoser.totalLosses,
      "totalCoins": updatedLoser.totalCoins,
      "totalMatches": updatedLoser.totalMatches,
    });
  }

  // draw match then update
  Future<void> updateDraw(RoomModel roomData) async {
    UserModel player1 = roomData.player1!;
    UserModel player2 = roomData.player2!;

    player1.totalDraws = (int.parse(player1.totalDraws ?? '0') + 1).toString();
    player1.totalMatches =
        (int.parse(player1.totalMatches ?? '0') + 1).toString();

    player2.totalDraws = (int.parse(player2.totalDraws ?? '0') + 1).toString();
    player2.totalMatches =
        (int.parse(player2.totalMatches ?? '0') + 1).toString();

    await db.collection("rooms").doc(roomData.id).update({
      "player1": player1.toJson(),
      "player2": player2.toJson(),
    });

    await db.collection("users").doc(player1.id).update({
      "totalDraws": player1.totalDraws,
      "totalMatches": player1.totalMatches,
    });
    await db.collection("users").doc(player2.id).update({
      "totalDraws": player2.totalDraws,
      "totalMatches": player2.totalMatches,
    });
  }
}

/// PlayAgainDialog Widget inside MultiPlayerController.dart file

class PlayAgainDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final RoomModel roomData;
  final bool showCrown;
  final bool isWinner;
  final MultiPlayerController controller;

  const PlayAgainDialog({
    Key? key,
    required this.title,
    required this.subtitle,
    required this.roomData,
    required this.controller,
    this.showCrown = false,
    this.isWinner = false,
  }) : super(key: key);

  @override
  State<PlayAgainDialog> createState() => _PlayAgainDialogState();
}

class _PlayAgainDialogState extends State<PlayAgainDialog> {
  bool opponentWantsPlayAgain = false;
  bool userWantsPlayAgain = false;
  late final String currentUserId;

  @override
  void initState() {
    super.initState();
    currentUserId = Get.find<UserModel>().id!;

    // Listen for playAgain field changes in room doc
    widget.controller.playAgainListener?.cancel();
    widget.controller.playAgainListener = widget.controller.db
        .collection("rooms")
        .doc(widget.roomData.id)
        .snapshots()
        .listen((doc) {
      if (!doc.exists) return;
      RoomModel updatedRoom = RoomModel.fromJson(doc.data()!);
      final isPlayer1 = widget.roomData.player1?.id == currentUserId;
      final playAgainFieldOpponent =
          isPlayer1 ? 'playAgainPlayer2' : 'playAgainPlayer1';
      final playAgainFieldUser =
          isPlayer1 ? 'playAgainPlayer1' : 'playAgainPlayer2';

      if (mounted) {
        setState(() {
          opponentWantsPlayAgain =
              updatedRoom.toJson()[playAgainFieldOpponent] ?? false;
          userWantsPlayAgain =
              updatedRoom.toJson()[playAgainFieldUser] ?? false;
        });
      }
    });
  }

  @override
  void dispose() {
    widget.controller.playAgainListener?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPlayer1 = widget.roomData.player1?.id == currentUserId;

    return AlertDialog(
      title: Column(
        children: [
          if (widget.showCrown) SvgPicture.asset(IconsPath.kingIcon, width: 60),
          Text(widget.title,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.subtitle),
          const SizedBox(height: 15),

          // ✅ Show message if opponent clicked Play Again
          if (opponentWantsPlayAgain)
            Text(
              "Your opponent wants to play again!",
              style: const TextStyle(color: Colors.green),
            ),

          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              ElevatedButton(
                onPressed: userWantsPlayAgain
                    ? null
                    : () {
                        widget.controller.handlePlayAgain(widget.roomData,
                            isPlayer1: isPlayer1);
                      },
                child: Text(userWantsPlayAgain ? "Waiting..." : "Play Again"),
              ),
              ElevatedButton(
                onPressed: () async {
                  // If user already pressed Play Again, cancel it
                  if (userWantsPlayAgain) {
                    await widget.controller.db
                        .collection("rooms")
                        .doc(widget.roomData.id)
                        .update({
                      isPlayer1 ? "playAgainPlayer1" : "playAgainPlayer2":
                          false,
                    });
                  }
                  widget.controller.playAgainListener?.cancel();
                  if (widget.controller._currentDialogContext != null) {
                    Navigator.of(widget.controller._currentDialogContext!)
                        .pop();
                    widget.controller._currentDialogContext = null;
                  }
                  Get.offAll(const HomePage());
                },
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text(
                  "Cancel",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
