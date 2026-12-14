import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../screens/home_feed_screen.dart';
import '../screens/channels_screen.dart';
import '../screens/profile_screen.dart';
import 'call_screen.dart';
import '../screens/profile_editor_screen.dart';
import '../screens/contact_qr_screen.dart';

const cyan = Color(0xFF4DD0E1);
const navy = Color(0xFF0A1A2F);
final db = FirebaseFirestore.instance;
final auth = FirebaseAuth.instance;
const uuid = Uuid();

String cleanUsername(String s) => s.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
bool validUsername(String s) => RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(s);
String errorText(Object e) {
  if (e is FirebaseAuthException) {
    if (e.code == 'email-already-in-use') return 'An account already exists for this email.';
    if (e.code == 'invalid-email') return 'Enter a valid email address.';
    if (e.code == 'weak-password') return 'Password must contain at least 6 characters.';
    if (['user-not-found','wrong-password','invalid-credential'].contains(e.code)) return 'Email or password is incorrect.';
    if (e.code == 'network-request-failed') return 'Network unavailable. Check your connection.';
  }
  if (e is FirebaseException) {
    if (e.code == 'permission-denied') return 'Permission denied. Publish the supplied Firestore rules.';
    if (e.code == 'unavailable') return 'Firebase is temporarily unavailable. Try again when online.';
    return e.message ?? e.code;
  }
  return e.toString().replaceFirst('Bad state: ', '');
}

Future<void> createProfile(User user, String username, String displayName) async {
  final name = cleanUsername(username);
  final display = displayName.trim();
  if (!validUsername(name)) throw StateError('Username must be 3–24 lowercase letters, numbers or underscores.');
  if (display.isEmpty || display.length > 60) throw StateError('Enter a display name (maximum 60 characters).');
  if (['admin','support','system','dejavu'].contains(name)) throw StateError('That username is reserved.');
  final nameRef = db.collection('usernames').doc(name);
  final userRef = db.collection('users').doc(user.uid);
  final publicRef = db.collection('publicProfiles').doc(user.uid);
  await db.runTransaction((tx) async {
    final reserved = await tx.get(nameRef);
    if (reserved.exists && reserved.data()?['uid'] != user.uid) throw StateError('That username is already taken.');
    final old = await tx.get(userRef);
    if (old.exists) {
      if (old.data()?['username'] == name) return;
      throw StateError('This account already has a profile. Sign in instead.');
    }
    tx.set(nameRef, {'uid':user.uid,'username':name,'createdAt':FieldValue.serverTimestamp()});
    tx.set(userRef, {
      'uid':user.uid,'username':name,'displayName':display,'bio':'',
      'email':user.email ?? '', 'photoUrl':'','createdAt':FieldValue.serverTimestamp(),
      'updatedAt':FieldValue.serverTimestamp(), 'usernameUpdatedAt':FieldValue.serverTimestamp(),
    });
    tx.set(publicRef, {
      'uid':user.uid,'username':name,'displayName':display,'bio':'','photoUrl':'',
      'updatedAt':FieldValue.serverTimestamp(),
    });
  });
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: auth.authStateChanges(),
    builder: (context, a) {
      if (a.connectionState == ConnectionState.waiting) return const LoadingPage();
      final user = a.data;
      if (user == null) return const LoginPage();
      return StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(
        stream: db.collection('users').doc(user.uid).snapshots(),
        builder: (context, p) {
          if (p.hasError) return ErrorPage(message:errorText(p.error!));
          if (!p.hasData) return const LoadingPage();
          return p.data!.exists ? const MainPage() : SetupPage(user:user);
        },
      );
    },
  );
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});
  @override Widget build(BuildContext context) => const Scaffold(body:Center(child:CircularProgressIndicator(color:cyan)));
}
class ErrorPage extends StatelessWidget {
  const ErrorPage({super.key,required this.message});
  final String message;
  @override Widget build(BuildContext context) => Scaffold(body:Center(child:Padding(
    padding:const EdgeInsets.all(24),child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.cloud_off,color:cyan,size:48),const SizedBox(height:14),
      const Text('De~javu could not load your data',style:TextStyle(fontSize:20,fontWeight:FontWeight.bold)),
      const SizedBox(height:8),Text(message,textAlign:TextAlign.center),
      const SizedBox(height:18),FilledButton(onPressed:()=>auth.signOut(),child:const Text('Sign out')),
    ]),
  )));
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState()=>_LoginPageState();
}
class _LoginPageState extends State<LoginPage> {
  final email=TextEditingController(), password=TextEditingController(), username=TextEditingController(), display=TextEditingController();
  bool register=false,busy=false,hide=true; String? error;
  @override void dispose(){email.dispose();password.dispose();username.dispose();display.dispose();super.dispose();}
  Future<void> submit() async {
    setState(() { busy=true; error=null; });
    User? created;
    try {
      if(email.text.trim().isEmpty || password.text.length<6) throw StateError('Enter a valid email and a password of at least 6 characters.');
      if(register){
        created=(await auth.createUserWithEmailAndPassword(email:email.text.trim(),password:password.text)).user;
        if(created==null) throw StateError('Account creation failed.');
        await createProfile(created,username.text,display.text.isEmpty?email.text.split('@').first:display.text);
      } else {
        // Never leave an existing user trapped on an endless "Please wait".
        // A timeout gives the user control again if the network/Auth request stalls.
        await auth.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        ).timeout(
          const Duration(seconds: 25),
          onTimeout: () => throw TimeoutException(
            'Sign-in is taking too long. Check your internet connection and try again.',
          ),
        );
      }
    } on TimeoutException catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch(e) {
      if(created!=null){try{await created.delete();}catch(_){}}
      if(mounted)setState(()=>error=errorText(e));
    } finally {if(mounted)setState(()=>busy=false);}
  }
  Future<void> reset() async {
    if(email.text.trim().isEmpty){setState(()=>error='Enter your email first.');return;}
    try{await auth.sendPasswordResetEmail(email:email.text.trim());if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Password reset email sent.')));}
    catch(e){if(mounted)setState(()=>error=errorText(e));}
  }
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(
    padding:const EdgeInsets.all(24),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Icon(Icons.bolt_rounded,color:cyan,size:64),const SizedBox(height:12),
      const Text('De~javu',textAlign:TextAlign.center,style:TextStyle(fontSize:34,fontWeight:FontWeight.w800)),
      const Text('Conversations that bring us closer.',textAlign:TextAlign.center),const SizedBox(height:28),
      if(register)...[
        TextField(controller:display,decoration:const InputDecoration(labelText:'Display name')),
        const SizedBox(height:10),
        TextField(controller:username,autocorrect:false,decoration:const InputDecoration(labelText:'Username',prefixText:'@',helperText:'3–24 lowercase letters, numbers or underscores')),
        const SizedBox(height:10),
      ],
      TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email',prefixIcon:Icon(Icons.email_outlined))),
      const SizedBox(height:10),
      TextField(controller:password,obscureText:hide,decoration:InputDecoration(labelText:'Password',prefixIcon:const Icon(Icons.lock_outline),suffixIcon:IconButton(onPressed:()=>setState(()=>hide=!hide),icon:Icon(hide?Icons.visibility:Icons.visibility_off)))),
      if(error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(error!,style:const TextStyle(color:Colors.redAccent))),
      const SizedBox(height:18),
      FilledButton(onPressed:busy?null:submit,child:Text(busy?'Please wait…':register?'Create account':'Sign in')),
      if(!register)TextButton(onPressed:reset,child:const Text('Forgot password?')),
      TextButton(onPressed:busy?null:()=>setState(() { register=!register; error=null; }),child:Text(register?'Already have an account? Sign in':'New here? Create an account')),
    ])),
  ))));
}

class SetupPage extends StatefulWidget {
  const SetupPage({super.key,required this.user}); final User user;
  @override State<SetupPage> createState()=>_SetupPageState();
}
class _SetupPageState extends State<SetupPage>{
  final username=TextEditingController(),display=TextEditingController();bool busy=false;String? error;
  @override void initState(){super.initState();display.text=widget.user.email?.split('@').first??'';}
  @override void dispose(){username.dispose();display.dispose();super.dispose();}
  Future<void> save()async{setState(() { busy=true; error=null; });try{await createProfile(widget.user,username.text,display.text);}catch(e){if(mounted)setState(()=>error=errorText(e));}finally{if(mounted)setState(()=>busy=false);}}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Complete your profile')),body:ListView(padding:const EdgeInsets.all(22),children:[
    TextField(controller:display,decoration:const InputDecoration(labelText:'Display name')),const SizedBox(height:12),
    TextField(controller:username,decoration:const InputDecoration(labelText:'Username',prefixText:'@')),if(error!=null)Text(error!,style:const TextStyle(color:Colors.redAccent)),
    const SizedBox(height:18),FilledButton(onPressed:busy?null:save,child:Text(busy?'Saving…':'Save profile')),
  ]));
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    _syncPublicProfile();
  }

  Future<void> _syncPublicProfile() async {
    try {
      final uid = auth.currentUser!.uid;
      final snapshot = await db.collection('users').doc(uid).get();
      final data = snapshot.data();
      if (data == null) return;
      await db.collection('publicProfiles').doc(uid).set({
        'uid': uid,
        'username': data['username'] ?? '',
        'displayName': data['displayName'] ?? '',
        'bio': data['bio'] ?? '',
        'photoUrl': data['photoUrl'] ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // A later profile save retries the public directory sync.
    }
  }

  Future<void> findContact() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const FindContactDialog(),
    );
    if (result == null || !mounted) return;
    try {
      await FirebaseFunctions.instance.httpsCallable('addContactByUid').call({'contactUid': result['uid']});
      final id = await createOrGetChat(result);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => ChatPage(
          chatId: id,
          otherUid: result['uid'],
          username: result['username'],
        ),
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorText(e))),
        );
      }
    }
  }

  void openSettings() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => const SettingsPage(),
    ));
  }

  void editProfile() {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => const ProfileEditorScreen(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeFeedScreen(),
      ChatsPage(onAdd: findContact),
      ContactsPage(onAdd: findContact),
      const ChannelsScreen(),
      ProfileScreen(onSettings: openSettings, onEditProfile: editProfile),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.auto_awesome, color: Colors.white),
          SizedBox(width: 8),
          Text('Dejavu', style: TextStyle(
            color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: .2,
          )),
        ]),
        flexibleSpace: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6638E8), Color(0xFF426FEF)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            onPressed: findContact,
            icon: const Icon(Icons.search, color: Colors.white),
            tooltip: 'Find people',
          ),
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => const CallsPage(),
            )),
            icon: const Icon(Icons.call_outlined, color: Colors.white),
            tooltip: 'Calls',
          ),
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactQrScreen())),
            icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
            tooltip: 'Add by QR',
          ),
          IconButton(
            onPressed: openSettings,
            icon: const Icon(Icons.tune_rounded, color: Colors.white),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFFFBF9FF),
        indicatorColor: const Color(0xFFE6DEFF),
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: Color(0xFF673DE6)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble, color: Color(0xFF673DE6)),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.contacts_outlined),
            selectedIcon: Icon(Icons.contacts, color: Color(0xFF673DE6)),
            label: 'Contacts',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_mosaic_outlined),
            selectedIcon: Icon(Icons.auto_awesome_mosaic, color: Color(0xFF673DE6)),
            label: 'Channels',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Color(0xFF673DE6)),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class Avatar extends StatelessWidget{
  const Avatar({super.key,required this.path,this.radius=22});final String path;final double radius;
  @override Widget build(BuildContext context){final ok=path.isNotEmpty&&File(path).existsSync();return CircleAvatar(radius:radius,backgroundColor:const Color(0xFF173B55),backgroundImage:ok?FileImage(File(path)):null,child:ok?null:Icon(Icons.person,color:cyan,size:radius*1.2));}
}

class ChatsPage extends StatefulWidget {
  const ChatsPage({super.key, required this.onAdd});
  final VoidCallback onAdd;

  @override
  State<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<ChatsPage> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser!.uid;
    final chats = db.collection('chats')
        .where('members', arrayContains: uid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots();
    final pinsRef = db.collection('users').doc(uid)
        .collection('settings').doc('chatPreferences');

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onAdd,
        backgroundColor: cyan,
        foregroundColor: navy,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add Contact'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: pinsRef.snapshots(),
        builder: (context, prefs) {
          final pinnedIds = List<String>.from(
            prefs.data?.data()?['pinnedChatIds'] ?? const <String>[],
          );
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: chats,
            builder: (context, snapshot) {
              if (snapshot.hasError) return InlineError(message: errorText(snapshot.error!));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: cyan));

              final docs = snapshot.data!.docs.where((doc) {
                final data = doc.data();
                final usernames = Map<String, dynamic>.from(data['usernames'] ?? {});
                final other = List<String>.from(data['members'] ?? [])
                    .firstWhere((member) => member != uid, orElse: () => '');
                final name = (usernames[other] as String? ?? '').toLowerCase();
                final last = (data['lastMessage'] as String? ?? '').toLowerCase();
                return query.isEmpty || name.contains(query) || last.contains(query);
              }).toList();
              docs.sort((a, b) {
                final ap = pinnedIds.contains(a.id) ? 1 : 0;
                final bp = pinnedIds.contains(b.id) ? 1 : 0;
                return bp.compareTo(ap);
              });

              if (docs.isEmpty) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
                  children: [
                    _chatSearch(),
                    const SizedBox(height: 30),
                    EmptyState(
                      icon: Icons.forum_outlined,
                      title: query.isEmpty ? 'Your conversations start here' : 'No matching chats',
                      subtitle: query.isEmpty ? 'Find someone by username and say hello.' : 'Try another name or message.',
                      action: query.isEmpty
                          ? FilledButton.icon(onPressed: widget.onAdd, icon: const Icon(Icons.person_add), label: const Text('Find a contact'))
                          : const SizedBox.shrink(),
                    ),
                  ],
                );
              }

              final pinned = docs.where((d) => pinnedIds.contains(d.id)).toList();
              final all = docs.where((d) => !pinnedIds.contains(d.id)).toList();
              return ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
                children: [
                  _chatSearch(),
                  if (pinned.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                      child: Text('📌 PINNED', style: TextStyle(color: Color(0xFF673DE6), fontWeight: FontWeight.w800)),
                    ),
                    for (final doc in pinned) _chatTile(context, doc, uid, pinsRef, true),
                  ],
                  const SizedBox(height: 14),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                    child: Text('ALL CHATS', style: TextStyle(color: Color(0xFF673DE6), fontWeight: FontWeight.w800)),
                  ),
                  for (final doc in all) _chatTile(context, doc, uid, pinsRef, false),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _chatSearch() {
    return TextField(
      onChanged: (value) => setState(() => query = value.trim().toLowerCase()),
      decoration: InputDecoration(
        hintText: 'Search chats, messages, contacts…',
        prefixIcon: const Icon(Icons.search, color: Color(0xFF673DE6)),
        filled: true,
        fillColor: const Color(0xFFEDE8FF),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _chatTile(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    String uid,
    DocumentReference<Map<String, dynamic>> pinsRef,
    bool pinned,
  ) {
    final data = doc.data();
    final members = List<String>.from(data['members'] ?? []);
    final other = members.firstWhere((x) => x != uid, orElse: () => '');
    final names = Map<String, dynamic>.from(data['usernames'] ?? {});
    final name = names[other] as String? ?? 'Contact';
    final time = data['lastMessageAt'];

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 7),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      child: ListTile(
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: const Color(0xFFE5DEFF),
          child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
              style: const TextStyle(color: Color(0xFF673DE6), fontWeight: FontWeight.bold)),
        ),
        title: Row(children: [
          Expanded(child: Text(name.startsWith('@') ? name : '@$name',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold))),
          if (pinned) const Icon(Icons.push_pin, size: 15, color: Color(0xFF673DE6)),
        ]),
        subtitle: Text(
          data['lastMessage'] as String? ?? 'Start a conversation',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: doc.reference.collection('messages').where('isRead', isEqualTo: false).snapshots(),
            builder: (context, unread) {
              final hasUnread = unread.hasData && unread.data!.docs.any((m) => m.data()['senderId'] != uid);
              return hasUnread
                  ? Container(width: 9, height: 9, margin: const EdgeInsets.only(right: 7),
                      decoration: const BoxDecoration(color: cyan, shape: BoxShape.circle))
                  : const SizedBox.shrink();
            },
          ),
          Text(time is Timestamp ? DateFormat('HH:mm').format(time.toDate()) : '',
              style: Theme.of(context).textTheme.labelSmall),
          PopupMenuButton<String>(
            tooltip: 'Chat options',
            onSelected: (value) async {
              if (value == 'pin') {
                await pinsRef.set({'pinnedChatIds': FieldValue.arrayUnion([doc.id])}, SetOptions(merge: true));
              } else if (value == 'unpin') {
                await pinsRef.set({'pinnedChatIds': FieldValue.arrayRemove([doc.id])}, SetOptions(merge: true));
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: pinned ? 'unpin' : 'pin',
                  child: Text(pinned ? 'Unpin chat' : 'Pin chat')),
            ],
          ),
        ]),
        onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => ChatPage(chatId: doc.id, otherUid: other, username: name),
        )),
      ),
    );
  }
}

class ContactsPage extends StatelessWidget {
  const ContactsPage({super.key, required this.onAdd});
  final VoidCallback onAdd;

  Future<void> _openContact(BuildContext context, String uid, String username) async {
    try {
      final id = await createOrGetChat({'uid': uid, 'username': username});
      if (!context.mounted) return;
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => ChatPage(chatId: id, otherUid: uid, username: username),
      ));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorText(error))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser?.uid;
    if (uid == null) return const Center(child: Text('Sign in to view contacts.'));
    final contacts = db.collection('users').doc(uid).collection('contacts')
        .orderBy('addedAt', descending: true).snapshots();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onAdd,
        backgroundColor: cyan,
        foregroundColor: navy,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add contact'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: contacts,
        builder: (context, snapshot) {
          if (snapshot.hasError) return InlineError(message: errorText(snapshot.error!));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: cyan));
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return EmptyState(
              icon: Icons.contacts_outlined,
              title: 'Your contacts will appear here',
              subtitle: 'Add someone by username or scan their De~javu QR code.',
              action: FilledButton.icon(onPressed: onAdd,
                icon: const Icon(Icons.person_add_alt_1), label: const Text('Find people')),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final contact = docs[index].data();
              final contactUid = contact['uid'] as String? ?? docs[index].id;
              final username = contact['username'] as String? ??
                  contact['lastKnownUsername'] as String? ?? 'user';
              return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                future: db.collection('publicProfiles').doc(contactUid).get(),
                builder: (context, profileSnapshot) {
                  final profile = profileSnapshot.data?.data() ?? const <String, dynamic>{};
                  final display = (profile['displayName'] as String?)?.trim();
                  final title = display != null && display.isNotEmpty ? display : '@$username';
                  final photo = profile['photoUrl'] as String? ?? '';
                  return Card(
                    color: Colors.white,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundImage: photo.startsWith('https://') ? NetworkImage(photo) : null,
                        child: photo.startsWith('https://') ? null : Text(
                          username.isEmpty ? '?' : username[0].toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('@$username'),
                      trailing: const Icon(Icons.chat_bubble_outline, color: Color(0xFF673DE6)),
                      onTap: () => _openContact(context, contactUid, username),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class FindContactDialog extends StatefulWidget{const FindContactDialog({super.key});@override State<FindContactDialog> createState()=>_FindContactDialogState();}
class _FindContactDialogState extends State<FindContactDialog>{
  final controller=TextEditingController();bool busy=false,notFound=false;String? message;Map<String,dynamic>? profile;
  @override void dispose(){controller.dispose();super.dispose();}
  Future<void> search()async{
    final name=cleanUsername(controller.text);
    if(!validUsername(name)){setState(()=>message='Enter a valid username (3–24 characters).');return;}
    setState(() { busy=true; message=null; profile=null; notFound=false; });
    try{
      final result=await db.collection('publicProfiles').where('username',isEqualTo:name).limit(1).get();
      if(result.docs.isEmpty){setState(() { notFound=true; message='User not found'; });}
      else if(result.docs.first.id==auth.currentUser!.uid){setState(()=>message='That is your own username.');}
      else{setState(()=>profile={...result.docs.first.data(),'uid':result.docs.first.id});}
    }catch(e){setState(()=>message=errorText(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>AlertDialog(title:const Text('Add Contact'),content:SizedBox(width:380,child:Column(mainAxisSize:MainAxisSize.min,children:[
    const Text('Enter the username of the person you want to add to De~javu.'),
    const SizedBox(height:12),TextField(controller:controller,autofocus:true,decoration:const InputDecoration(labelText:'Username',prefixText:'@'),onSubmitted:(_)=>search()),
    if(busy)const Padding(padding:EdgeInsets.only(top:12),child:LinearProgressIndicator(color:cyan)),
    if(message!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(message!,style:TextStyle(color:notFound?Colors.orangeAccent:Colors.redAccent))),
    if(profile!=null)Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),title:Text(profile!['displayName']??profile!['username']),subtitle:Text('@'+profile!['username']))),
  ])),actions:[
    TextButton(onPressed:busy?null:()=>Navigator.pop(context),child:const Text('Cancel')),
    TextButton(onPressed:busy?null:search,child:const Text('Search')),
    FilledButton(onPressed:profile==null?null:()=>Navigator.pop(context,profile),child:const Text('Add')),
  ]);
}

Future<String> createOrGetChat(Map<String,dynamic> other)async{
  final me=auth.currentUser!,otherUid=other['uid'] as String;
  if(me.uid==otherUid)throw StateError('You cannot chat with yourself.');
  final my=await db.collection('users').doc(me.uid).get();final myName=my.data()?['username']??'';
  final members=[me.uid,otherUid]..sort();final id=members.join('_');final ref=db.collection('chats').doc(id);
  await db.runTransaction((tx)async{
    final existing=await tx.get(ref);
    if(existing.exists){final saved=List<String>.from(existing.data()?['members']??[]);if(saved.length!=2||!saved.contains(me.uid)||!saved.contains(otherUid))throw StateError('Invalid chat membership.');}
    else{tx.set(ref,{'members':members,'usernames':{me.uid:myName,otherUid:other['username']},'lastMessage':'','lastMessageAt':FieldValue.serverTimestamp(),'createdAt':FieldValue.serverTimestamp()});}
  });
  return id;
}

class ChatPage extends StatefulWidget{
  const ChatPage({super.key,required this.chatId,required this.otherUid,required this.username});
  final String chatId,otherUid,username;
  @override State<ChatPage> createState()=>_ChatPageState();
}
class _ChatPageState extends State<ChatPage>{
  final composer=TextEditingController();bool sending=false;String? sendError;
  StreamSubscription<QuerySnapshot<Map<String,dynamic>>>? messageSub;
  @override void initState() {
    super.initState();
    messageSub = db.collection('chats').doc(widget.chatId)
        .collection('messages').snapshots().listen((snapshot) async {
      final uid = auth.currentUser?.uid;
      if (uid == null) return;
      final unread = snapshot.docs.where((doc) {
        final data = doc.data();
        return data['senderId'] != uid && data['isRead'] == false;
      }).toList();
      if (unread.isEmpty) return;
      final batch = db.batch();
      for (final doc in unread) {
        batch.update(doc.reference, {'isRead': true});
      }
      try { await batch.commit(); } catch (_) { /* retry on next snapshot */ }
    });
  }
  @override void dispose(){messageSub?.cancel();composer.dispose();super.dispose();}
  Future<void> send()async{
    final text=composer.text.trim();if(text.isEmpty||sending)return;composer.clear();setState(() { sending=true; sendError=null; });
    final uid=auth.currentUser!.uid,id=uuid.v4();final chat=db.collection('chats').doc(widget.chatId);final msg=chat.collection('messages').doc(id);Object? failure;
    for(var attempt=0;attempt<5;attempt++){
      try{
        final batch=db.batch();
        batch.set(msg,{'senderId':uid,'text':text,'originalText':text,'createdAt':FieldValue.serverTimestamp(),'isRead':false});
        batch.update(chat,{'lastMessage':text,'lastMessageAt':FieldValue.serverTimestamp()});
        await batch.commit();failure=null;break;
      }catch(e){failure=e;if(attempt<4)await Future<void>.delayed(Duration(milliseconds:400*(1<<attempt)));}
    }
    if(mounted)setState(() { sending=false; sendError=failure==null?null:errorText(failure); if(failure!=null){composer.text=text; composer.selection=TextSelection.collapsed(offset:text.length);} });
  }
  Future<void> startCall({required bool video}) async {
    try {
      final callId = await DeJavuCallService().createCall(
        conversationId: widget.chatId,
        peerUid: widget.otherUid,
        peerName: widget.username,
        video: video,
      );
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(
        builder: (_) => DeJavuCallScreen(
          callId: callId,
          peerUid: widget.otherUid,
          peerName: widget.username,
          video: video,
          isCaller: true,
        ),
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start call: ' + errorText(e))),
        );
      }
    }
  }

  @override Widget build(BuildContext context){
    final uid=auth.currentUser!.uid;final stream=db.collection('chats').doc(widget.chatId).collection('messages').orderBy('createdAt',descending:true).snapshots();
    return Scaffold(appBar:AppBar(title:Text('@'+widget.username),actions:[
      IconButton(onPressed:()=>startCall(video:false),icon:const Icon(Icons.call_outlined),tooltip:'Voice call'),
      IconButton(onPressed:()=>startCall(video:true),icon:const Icon(Icons.videocam_outlined),tooltip:'Video call'),
    ]),body:Column(children:[
      if(sendError!=null)MaterialBanner(content:Text('Message not sent: '+sendError!),leading:const Icon(Icons.sync_problem),actions:[TextButton(onPressed:()=>setState(()=>sendError=null),child:const Text('Dismiss')),TextButton(onPressed:send,child:const Text('Retry'))]),
      Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:stream,builder:(c,s){
        if(s.hasError)return InlineError(message:errorText(s.error!));if(!s.hasData)return const Center(child:CircularProgressIndicator(color:cyan));final docs=s.data!.docs;
        if(docs.isEmpty)return const EmptyState(icon:Icons.waving_hand_outlined,title:'No messages yet. Say hi',subtitle:'Your conversation is ready when you are.');
        return ListView.builder(reverse:true,padding:const EdgeInsets.all(12),itemCount:docs.length,itemBuilder:(c,i){
          final d=docs[i].data(),mine=d['senderId']==uid,stamp=d['createdAt'];final time=stamp is Timestamp?DateFormat('HH:mm').format(stamp.toDate()):'';
          return Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Container(
            constraints:BoxConstraints(maxWidth:MediaQuery.sizeOf(c).width*.78),margin:const EdgeInsets.symmetric(vertical:4),padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),
            decoration:BoxDecoration(color:mine?cyan:Colors.white12,borderRadius:BorderRadius.circular(18)),
            child:Column(crossAxisAlignment:CrossAxisAlignment.end,children:[Text(d['text']??'',style:TextStyle(color:mine?navy:Colors.white,fontSize:15)),if(time.isNotEmpty)Text(time,style:TextStyle(fontSize:10,color:mine?navy.withOpacity(.65):Colors.white54))]),
          ));
        });
      })),
      SafeArea(top:false,child:Padding(padding:const EdgeInsets.fromLTRB(10,7,10,10),child:Row(children:[
        Expanded(child:TextField(controller:composer,minLines:1,maxLines:5,decoration:const InputDecoration(hintText:'Message…'))),
        const SizedBox(width:8),IconButton.filled(onPressed:sending?null:send,style:IconButton.styleFrom(backgroundColor:cyan,foregroundColor:navy),icon:sending?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:navy)):const Icon(Icons.send)),
      ]))),
    ]));
  }
}

class MomentsPage extends StatefulWidget{const MomentsPage({super.key});@override State<MomentsPage> createState()=>_MomentsPageState();}
class _MomentsPageState extends State<MomentsPage>{
  final text=TextEditingController();bool posting=false;String? error;
  @override void dispose(){text.dispose();super.dispose();}
  Future<void> post()async{
    final value=text.text.trim();if(value.isEmpty||posting)return;setState(() { posting=true; error=null; });
    try{final uid=auth.currentUser!.uid;final user=await db.collection('users').doc(uid).get();await db.collection('moments').add({'userId':uid,'username':user.data()?['username']??'user','text':value,'type':'text','createdAt':FieldValue.serverTimestamp(),'likes':<String>[]});text.clear();}
    catch(e){if(mounted)setState(()=>error=errorText(e));}finally{if(mounted)setState(()=>posting=false);}
  }
  @override Widget build(BuildContext context){
    final uid=auth.currentUser!.uid;
    return Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
        TextField(controller:text,minLines:2,maxLines:4,maxLength:500,decoration:const InputDecoration(border:InputBorder.none,hintText:'Share what is happening…')),
        Row(children:[if(error!=null)Expanded(child:Text(error!,style:const TextStyle(color:Colors.redAccent))),const Spacer(),FilledButton(onPressed:posting?null:post,child:Text(posting?'Posting…':'Post'))]),
      ])))),
      Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:db.collection('moments').orderBy('createdAt',descending:true).snapshots(),builder:(c,s){
        if(s.hasError)return InlineError(message:errorText(s.error!));if(!s.hasData)return const Center(child:CircularProgressIndicator(color:cyan));final docs=s.data!.docs;
        if(docs.isEmpty)return const EmptyState(icon:Icons.auto_awesome_outlined,title:'No moments yet',subtitle:'Be the first to share something.');
        return ListView.builder(padding:const EdgeInsets.fromLTRB(12,0,12,16),itemCount:docs.length,itemBuilder:(c,i){
          final doc=docs[i],d=doc.data(),likes=List<String>.from(d['likes']??[]),stamp=d['createdAt'];final when=stamp is Timestamp?DateFormat('d MMM · HH:mm').format(stamp.toDate()):'Just now';final liked=likes.contains(uid);
          return Card(margin:const EdgeInsets.only(bottom:10),child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[const CircleAvatar(backgroundColor:Color(0xFF173B55),child:Icon(Icons.person,color:cyan)),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('@'+(d['username']??'user'),style:const TextStyle(fontWeight:FontWeight.bold)),Text(when,style:Theme.of(c).textTheme.labelSmall)]))]),
            const SizedBox(height:14),Text(d['text']??'',style:const TextStyle(fontSize:16,height:1.4)),
            Row(children:[IconButton(onPressed:()=>doc.reference.update({'likes':liked?FieldValue.arrayRemove([uid]):FieldValue.arrayUnion([uid])}),icon:Icon(liked?Icons.favorite:Icons.favorite_border,color:liked?Colors.pinkAccent:null)),Text(likes.length.toString())]),
          ])));
        });
      })),
    ]);
  }
}

class CallsPage extends StatelessWidget {
  const CallsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = auth.currentUser?.uid;
    if (uid == null) return const Center(child: Text('Sign in to view calls.'));
    final incoming = db.collection('calls')
        .where('calleeUid', isEqualTo: uid)
        .limit(30)
        .snapshots();
    return Scaffold(
      backgroundColor: const Color(0xFFFBF9FF),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: incoming,
        builder: (context, snapshot) {
          if (snapshot.hasError) return InlineError(message: errorText(snapshot.error!));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs.where((d) => d.data()['status'] == 'ringing').toList();
          if (docs.isEmpty) {
            return const EmptyState(
              icon: Icons.call_outlined,
              title: 'No incoming calls',
              subtitle: 'Voice and video calls from your De~javu contacts will appear here.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              const Text('Incoming calls', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              for (final doc in docs)
                Card(
                  color: Colors.white,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE7DFFF),
                      child: Icon(
                        doc.data()['media'] == 'video' ? Icons.videocam : Icons.call,
                        color: const Color(0xFF673DE6),
                      ),
                    ),
                    title: Text(doc.data()['callerName'] as String? ?? 'Dejavu contact'),
                    subtitle: Text(doc.data()['media'] == 'video' ? 'Incoming video call' : 'Incoming voice call'),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        IconButton(
                          tooltip: 'Decline',
                          onPressed: () => doc.reference.update({
                            'status': 'declined',
                            'updatedAt': FieldValue.serverTimestamp(),
                          }),
                          icon: const Icon(Icons.call_end, color: Colors.redAccent),
                        ),
                        IconButton(
                          tooltip: 'Answer',
                          onPressed: () => Navigator.push(context, MaterialPageRoute(
                            builder: (_) => DeJavuCallScreen(
                              callId: doc.id,
                              peerUid: doc.data()['callerUid'] as String,
                              peerName: doc.data()['callerName'] as String? ?? 'Contact',
                              video: doc.data()['media'] == 'video',
                              isCaller: false,
                            ),
                          )),
                          icon: const Icon(Icons.call, color: Colors.green),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class SettingsPage extends StatefulWidget{const SettingsPage({super.key});@override State<SettingsPage> createState()=>_SettingsPageState();}
class _SettingsPageState extends State<SettingsPage>{
  final display=TextEditingController(),username=TextEditingController(),bio=TextEditingController();
  String email='',photo='',audience='Everyone';bool loaded=false,saving=false,receipts=true,typing=true,translations=false;
  DocumentReference<Map<String,dynamic>> get userRef=>db.collection('users').doc(auth.currentUser!.uid);
  DocumentReference<Map<String,dynamic>> get prefsRef=>userRef.collection('settings').doc('preferences');
  @override void initState(){super.initState();load();}
  @override void dispose(){display.dispose();username.dispose();bio.dispose();super.dispose();}
  Future<void> load()async{
    try{final u=await userRef.get(),p=await prefsRef.get();final d=u.data()??{},v=p.data()??{};display.text=d['displayName']??'';username.text=d['username']??'';bio.text=d['bio']??'';email=d['email']??auth.currentUser?.email??'';photo=d['photoUrl']??'';receipts=v['readReceipts']??true;typing=v['typingIndicators']??true;translations=v['translations']??false;audience=v['momentsAudience']??'Everyone';}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(errorText(e))));}
    finally{if(mounted)setState(()=>loaded=true);}
  }
  Future<void> pickPhoto()async{try{final f=await ImagePicker().pickImage(source:ImageSource.gallery,imageQuality:80,maxWidth:1200);if(f!=null)setState(()=>photo=f.path);}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(errorText(e))));}}
  Future<void> saveProfile()async{
    final uid=auth.currentUser!.uid,name=cleanUsername(username.text);if(!validUsername(name)){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter a valid username.')));return;}
    setState(()=>saving=true);
    try{final newRef=db.collection('usernames').doc(name);final publicRef=db.collection('publicProfiles').doc(uid);await db.runTransaction((tx)async{
      final current=await tx.get(userRef);
      final old=current.data()?['username']??'';
      DocumentSnapshot<Map<String,dynamic>>? oldDoc;
      DocumentReference<Map<String,dynamic>>? oldRef;
      if(old.toString().isNotEmpty && old!=name){
        oldRef=db.collection('usernames').doc(old.toString());
        oldDoc=await tx.get(oldRef);
      }
      if(old!=name){
        final taken=await tx.get(newRef);
        if(taken.exists&&taken.data()?['uid']!=uid)throw StateError('That username is already taken.');
        tx.set(newRef,{'uid':uid,'username':name,'createdAt':FieldValue.serverTimestamp()});
        if(oldDoc!=null&&oldDoc.exists&&oldDoc.data()?['uid']==uid)tx.delete(oldRef!);
      }
      tx.update(userRef,{'username':name,'displayName':display.text.trim(),'bio':bio.text.trim(),'photoUrl':photo});
      tx.set(publicRef,{'uid':uid,'username':name,'displayName':display.text.trim(),'bio':bio.text.trim(),'photoUrl':photo,'updatedAt':FieldValue.serverTimestamp()});
    });if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Profile changes saved.')));}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(errorText(e))));}
    finally{if(mounted)setState(()=>saving=false);}
  }
  Future<void> savePrefs()async{try{await prefsRef.set({'readReceipts':receipts,'typingIndicators':typing,'momentsAudience':audience,'translations':translations,'updatedAt':FieldValue.serverTimestamp()},SetOptions(merge:true));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(errorText(e))));}}
  Future<void> resetPassword()async{try{await auth.sendPasswordResetEmail(email:auth.currentUser!.email!);if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Password reset email sent.')));}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(errorText(e))));}}
  Future<void> deleteAccount()async{
    final pass=TextEditingController();final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Delete Account'),content:TextField(controller:pass,obscureText:true,decoration:const InputDecoration(labelText:'Current password')),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,pass.text.isNotEmpty),child:const Text('Delete'))]));
    if(yes!=true){pass.dispose();return;}
    try{final user=auth.currentUser!;await user.reauthenticateWithCredential(EmailAuthProvider.credential(email:user.email!,password:pass.text));final d=await userRef.get(),name=d.data()?['username']??'';final b=db.batch();b.delete(userRef);b.delete(db.collection('publicProfiles').doc(user.uid));if(name.toString().isNotEmpty)b.delete(db.collection('usernames').doc(name));await b.commit();await user.delete();}
    catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(errorText(e))));}
    finally{pass.dispose();}
  }
  @override Widget build(BuildContext context){
    if(!loaded)return const Center(child:CircularProgressIndicator(color:cyan));
    return ListView(padding:const EdgeInsets.fromLTRB(12,8,12,28),children:[
      SizedBox(width:double.infinity,child:FilledButton.icon(
        onPressed:()=>showDialog<void>(context:context,builder:(c)=>AlertDialog(
          title:const Text('De~javu Pro'),
          content:const Text('Pro coming soon'),
          actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Close'))],
        )),
        icon:const Icon(Icons.workspace_premium_outlined),
        label:const Text('Go Pro'),
      )),
      Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Profile',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
        Center(child:Column(children:[Avatar(path:photo,radius:40),TextButton.icon(onPressed:pickPhoto,icon:const Icon(Icons.photo_camera_outlined),label:const Text('Change Profile Picture'))])),
        TextField(controller:username,decoration:const InputDecoration(labelText:'Username',prefixText:'@')),const SizedBox(height:9),
        TextField(controller:display,decoration:const InputDecoration(labelText:'Display name')),const SizedBox(height:9),
        TextField(controller:bio,maxLength:160,maxLines:3,decoration:const InputDecoration(labelText:'Bio')),const SizedBox(height:9),
        TextField(readOnly:true,controller:TextEditingController(text:email),decoration:const InputDecoration(labelText:'Email')),
        const SizedBox(height:12),SizedBox(width:double.infinity,child:FilledButton(onPressed:saving?null:saveProfile,child:Text(saving?'Saving…':'Save Changes'))),
      ]))),
      Card(child:Column(children:[
        const ListTile(title:Text('App Settings',style:TextStyle(fontWeight:FontWeight.bold))),
        SwitchListTile(title:const Text('Read receipts'),value:receipts,onChanged:(v){setState(()=>receipts=v);savePrefs();}),
        SwitchListTile(title:const Text('Typing indicators'),value:typing,onChanged:(v){setState(()=>typing=v);savePrefs();}),
        ListTile(title:const Text('Moments audience'),trailing:DropdownButton<String>(value:audience,items:const ['Everyone','Contacts','Only Me'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v){if(v!=null){setState(()=>audience=v);savePrefs();}})),
        SwitchListTile(title:const Text('Translations'),subtitle:const Text('Preference saved; no translation provider is connected.'),value:translations,onChanged:(v){setState(()=>translations=v);savePrefs();}),
      ])),
      Card(child:Column(children:[
        const ListTile(title:Text('Security',style:TextStyle(fontWeight:FontWeight.bold))),
        const ListTile(leading:Icon(Icons.password),title:Text('Password'),subtitle:Text('••••••••')),
        ListTile(leading:const Icon(Icons.lock_reset),title:const Text('Change Password'),onTap:resetPassword),
        ListTile(leading:const Icon(Icons.delete_forever,color:Colors.redAccent),title:const Text('Delete Account',style:TextStyle(color:Colors.redAccent)),onTap:deleteAccount),
      ])),
      const Card(child:Column(children:[ListTile(title:Text('About',style:TextStyle(fontWeight:FontWeight.bold))),ListTile(leading:Icon(Icons.info_outline),title:Text('De~javu'),subtitle:Text('Version 1.0.0 · Made with ♥'))])),
      TextButton.icon(onPressed:()=>auth.signOut(),icon:const Icon(Icons.logout),label:const Text('Logout')),
    ]);
  }
}

class InlineError extends StatelessWidget{const InlineError({super.key,required this.message});final String message;@override Widget build(BuildContext c)=>Center(child:Padding(padding:const EdgeInsets.all(24),child:Text(message,textAlign:TextAlign.center)));}
class EmptyState extends StatelessWidget{
  const EmptyState({super.key,required this.icon,required this.title,required this.subtitle,this.action});
  final IconData icon;final String title,subtitle;final Widget? action;
  @override Widget build(BuildContext c)=>Center(child:Padding(padding:const EdgeInsets.all(26),child:Column(mainAxisSize:MainAxisSize.min,children:[
    Icon(icon,color:cyan,size:52),const SizedBox(height:14),Text(title,textAlign:TextAlign.center,style:const TextStyle(fontSize:19,fontWeight:FontWeight.bold)),
    const SizedBox(height:8),Text(subtitle,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70)),if(action!=null)...[const SizedBox(height:16),action!],
  ])));
}
