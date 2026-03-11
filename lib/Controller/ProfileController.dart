import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import '../Configs/Massages.dart';
import '../Models/UserModel.dart';
import '../Pages/HomePage/HomePage.dart';
import '../Pages/UpdateProfile/UpdateProfile.dart';

class ProfileController extends GetxController {
  final ImagePicker picker = ImagePicker();
  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;
  RxBool isLoading = false.obs;
  RxString base64Image = "".obs;

  /// Optional: Control drawer from UI
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

  /// Navigate after login based on profile status
  Future<void> handleLoginNavigation() async {
    final user = auth.currentUser;

    if (user != null) {
      final doc = await db.collection("users").doc(user.uid).get();
      if (doc.exists &&
          doc.data()?['name'] != null &&
          doc.data()?['name'] != "") {
        Get.offAll(() => HomePage());
      } else {
        Get.offAll(() => UpdateProfile());
      }
    } else {
      errorMassage("User not signed in.");
    }
  }

  /// Pick an image from camera or gallery and convert to Base64
  Future<String> pickImage(ImageSource source) async {
    final XFile? image = await picker.pickImage(source: source);
    if (image != null) {
      File file = File(image.path);
      List<int> imageBytes = await file.readAsBytes();
      base64Image.value = base64Encode(imageBytes);
      return image.path;
    } else {
      return "";
    }
  }

  /// Update profile with name and image
  /// Keeps all previous fields and adds default ones if missing
  Future<void> updateProfile(String name) async {
    isLoading.value = true;
    try {
      if (name.trim().isEmpty) {
        errorMassage('Please Enter Your Name');
        isLoading.value = false;
        return;
      }

      final uid = auth.currentUser!.uid;
      final docRef = db.collection("users").doc(uid);
      final userDoc = await docRef.get();
      final existingData = userDoc.data() ?? {};

      // Build updated user data with default fallback values
      Map<String, dynamic> updatedData = {
        'id': uid,
        'name': name,
        'email': auth.currentUser!.email ?? '',
        'image': base64Image.value,
        'totalWins': existingData['totalWins'] ?? "0",
        'totalLosses': existingData['totalLosses'] ?? "0",
        'totalDraws': existingData['totalDraws'] ?? "0",
        'totalMatches': existingData['totalMatches'] ?? "0",
        'totalCoins': existingData['totalCoins'] ?? "10000",
        'role': existingData['role'] ?? "player",
        'yourTurn': existingData['yourTurn'] ?? false,
      };

      // Save the user document with merge to avoid data loss
      await docRef.set(updatedData, SetOptions(merge: true));

      successMassage('Profile Updated');
      Get.offAll(() => HomePage());
    } catch (e) {
      errorMassage('Profile Update Failed');
      print("Update error: $e");
    } finally {
      isLoading.value = false;
    }
  }

  /// Logout and navigate to login page
  Future<void> signOut() async {
    try {
      final GoogleSignIn _googleSignIn = GoogleSignIn();
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.signOut();
      }
      await auth.signOut();
      Get.offAllNamed('/auth');
    } catch (e) {
      print("Logout error: $e");
      Get.snackbar("Logout Failed", "Something went wrong while logging out.");
    }
  }
}
