import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'sign_in_screen.dart';
import 'home_screen.dart';
import 'profile_setup_screen.dart';
class AuthGate extends StatelessWidget {
 const AuthGate({super.key});
 @override Widget build(BuildContext context)=>StreamBuilder<User?>(
  stream:FirebaseAuth.instance.authStateChanges(),builder:(context,auth){
   if(auth.connectionState==ConnectionState.waiting)return const Scaffold(body:Center(child:CircularProgressIndicator()));
   final user=auth.data;if(user==null)return const SignInScreen();
   return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
    stream:FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
    builder:(context,profile){
     if(profile.connectionState==ConnectionState.waiting)return const Scaffold(body:Center(child:CircularProgressIndicator()));
     final data=profile.data?.data()??{};
     final username=data['username'], display=data['displayName'];
     if(username is! String||username.isEmpty||display is! String||display.trim().isEmpty)return const ProfileSetupScreen();
     return const HomeScreen();
    });
  });
}
