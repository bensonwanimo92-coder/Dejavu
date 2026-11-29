import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chats_screen.dart';

class HomeScreen extends StatefulWidget { const HomeScreen({super.key}); @override State<HomeScreen> createState()=>_HomeScreenState(); }
class _HomeScreenState extends State<HomeScreen>{int tab=0; @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('De~javu')),body: tab==0?const ChatsScreen():Center(child:Text(['','Moments','Calls','Settings'][tab])),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:const [NavigationDestination(icon:Icon(Icons.chat_bubble_outline),label:'Chats'),NavigationDestination(icon:Icon(Icons.auto_awesome),label:'Moments'),NavigationDestination(icon:Icon(Icons.call_outlined),label:'Calls'),NavigationDestination(icon:Icon(Icons.settings_outlined),label:'Settings')]),);
}
