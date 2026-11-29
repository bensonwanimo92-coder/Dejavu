import 'package:flutter/material.dart';
import 'chats_screen.dart';
import 'moments_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {const HomeScreen({super.key});@override State<HomeScreen> createState()=>_HomeScreenState();}
class _HomeScreenState extends State<HomeScreen>{int tab=0;static const titles=['Chats','Moments','Calls','Settings'];Widget page(){switch(tab){case 0:return const ChatsScreen();case 1:return const MomentsScreen();case 2:return const _CallsPage();default:return const SettingsScreen();}}@override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(titles[tab])),body:page(),bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),destinations:const[NavigationDestination(icon:Icon(Icons.chat_bubble_outline),label:'Chats'),NavigationDestination(icon:Icon(Icons.auto_awesome),label:'Moments'),NavigationDestination(icon:Icon(Icons.call_outlined),label:'Calls'),NavigationDestination(icon:Icon(Icons.settings_outlined),label:'Settings') ]));}
class _CallsPage extends StatelessWidget{const _CallsPage();@override Widget build(BuildContext c)=>const Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.call_outlined,size:64),SizedBox(height:12),Text('Calls'),SizedBox(height:8),Text('Voice and video calling integration is still in development.') ]));}
}