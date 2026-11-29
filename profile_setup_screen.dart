import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../services/profile_service.dart';
import '../models/profile.dart';
class ProfileSetupScreen extends StatefulWidget {
 const ProfileSetupScreen({super.key});
 @override State<ProfileSetupScreen> createState()=>_ProfileSetupScreenState();
}
class _ProfileSetupScreenState extends State<ProfileSetupScreen>{
 final name=TextEditingController(), username=TextEditingController(), bio=TextEditingController();
 bool busy=false; String? error;
 Future<void> submit() async {
  final n=name.text.trim(), u=DeJavuProfile.normalizeUsername(username.text);
  if(!DeJavuProfile.validDisplayName(n)){setState(()=>error='Enter a display name (1–60 characters).');return;}
  if(!DeJavuProfile.validUsername(u)){setState(()=>error='Username must be 3–24 characters (a-z, 0-9, underscore).');return;}
  setState(()=>busy=true); error=null;
  try{final service=ProfileService();await service.reserveUsername(u);await service.saveProfile(displayName:n,bio:bio.text);}
  on FirebaseFunctionsException catch(e){setState(()=>error=e.message??'Username reservation failed (${e.code}).');}
  catch(e){setState(()=>error='Could not save profile. Check connection and try again. ${e}');}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override void dispose(){name.dispose();username.dispose();bio.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
 const Icon(Icons.bolt,size:60,color:Color(0xff13c6d8)),const SizedBox(height:10),
 const Text('Set up your De~javu identity',textAlign:TextAlign.center,style:TextStyle(fontSize:24,fontWeight:FontWeight.bold)),
 const SizedBox(height:8),const Text('Choose a username so people can find and add you.',textAlign:TextAlign.center),
 const SizedBox(height:24),TextField(controller:name,decoration:const InputDecoration(labelText:'Display name',border:OutlineInputBorder())),
 const SizedBox(height:12),TextField(controller:username,autocorrect:false,enableSuggestions:false,decoration:const InputDecoration(prefixText:'@',labelText:'Username',helperText:'3–24 characters • letters, numbers, underscores',border:OutlineInputBorder()),onChanged:(v)=>username.value=username.value.copyWith(text:v.toLowerCase(),selection:TextSelection.collapsed(offset:v.length))),
 const SizedBox(height:12),TextField(controller:bio,maxLength:160,decoration:const InputDecoration(labelText:'Bio (optional)',border:OutlineInputBorder())),
 if(error!=null)Padding(padding:const EdgeInsets.all(8),child:Text(error!,style:const TextStyle(color:Colors.red))),
 const SizedBox(height:16),FilledButton(onPressed:busy?null:submit,child:Text(busy?'Saving profile…':'Finish setup')),
 ]))))));
}
