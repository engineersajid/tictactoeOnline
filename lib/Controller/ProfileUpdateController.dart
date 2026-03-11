// FILE: lib/Controller/ProfileUpdateController.dart

import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../Configs/Massages.dart';

class ProfileUpdateController extends GetxController {
  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseFirestore db = FirebaseFirestore.instance;
  final ImagePicker picker = ImagePicker();

  RxBool isLoading = false.obs;
  RxString base64Image = "".obs;

  /// Pick image from camera/gallery
  Future<String> pickImage(ImageSource source) async {
    try {
      final XFile? pickedImage = await picker.pickImage(source: source);
      if (pickedImage != null) {
        File file = File(pickedImage.path);
        List<int> imageBytes = await file.readAsBytes();
        base64Image.value = base64Encode(imageBytes);
        return pickedImage.path;
      } else {
        return "";
      }
    } catch (e) {
      errorMassage("Failed to pick image");
      return "";
    }
  }

  /// Update user name and/or profile image in Firestore
  Future<void> updateUserNameOrImage(String name) async {
    isLoading.value = true;

    try {
      final String uid = auth.currentUser!.uid;

      if (name.trim().isEmpty) {
        errorMassage("Name cannot be empty");
        isLoading.value = false;
        return;
      }

      // Prepare data to update (only changed fields)
      Map<String, dynamic> updatedData = {
        "name": name.trim(),
      };

      if (base64Image.value.isNotEmpty) {
        updatedData["image"] = base64Image.value;
      }

      // Update user doc without overwriting other fields like wins/loss/coins
      await db.collection("users").doc(uid).update(updatedData);

      successMassage("Profile updated successfully");

      // Optional: Refresh any cached user data if needed
      // e.g. if you have HomePageController: Get.find<HomePageController>().fetchUserData();

      Get.back(); // Go back to previous screen
    } catch (e) {
      errorMassage("Failed to update profile");
      print("Profile update error: $e");
    } finally {
      isLoading.value = false;
    }
  }
}
