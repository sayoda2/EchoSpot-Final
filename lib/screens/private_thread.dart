import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/private_service.dart';
import 'private_hub.dart' show PeerName;
import 'video_call.dart';
class PrivateThread extends StatefulWidget {
  const PrivateThread({super.key, required this.roomId, required this.peer}); final String roomId, peer;
  @override State<PrivateThread> createState()=>_PrivateThreadState();
}
class _PrivateThreadState extends State<PrivateThread> {
  final text=TextEditingController(); bool busy=false;
  late final room=PrivateService.room(widget.roomId);
  late final stream=room.collection('messages').orderBy('createdAt',descending:true).limit(100).snapshots(includeMetadataChanges:true);
  @override void dispose(){text.dispose();super.dispose();}
  void notice(String s){if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
  Future<void> send() async { final value=text.text.trim(); if(value.isEmpty||busy)return; setState(()=>busy=true); text.clear(); try{await PrivateService.send(widget.roomId,value);}catch(_){if(mounted&&text.text.isEmpty)text.text=value;notice('Message failed. Try again.');}finally{if(mounted)setState(()=>busy=false);} }
  Future<void> call({String? id}) async { if(!mounted)return; await Navigator.push(context,MaterialPageRoute(builder:(_)=>VideoCall(roomId:widget.roomId,callId:id))); }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:PeerName(uid:widget.peer),actions:[IconButton(icon:const Icon(Icons.videocam),tooltip:'Video call',onPressed:()=>call())]),body:SafeArea(child:Column(children:[
    Expanded(child:StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:stream,builder:(context,s){if(s.hasError)return const Center(child:Text('Chat unavailable.'));if(!s.hasData)return const Center(child:CircularProgressIndicator());final docs=s.data!.docs;
      if(!s.data!.metadata.isFromCache) { WidgetsBinding.instance.addPostFrameCallback((_) { if(mounted && ModalRoute.of(context)?.isCurrent==true) unawaited(room.get().then((d) async {if(d.exists&&PrivateService.unread(d.data()!))await PrivateService.seen(widget.roomId);}).catchError((Object _){})); }); }
      return ListView.builder(reverse:true,itemCount:docs.length,itemBuilder:(context,i){final d=docs[i].data();final mine=d['sender']==PrivateService.uid;final id=d['callId'] as String?;return Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Card(color:mine?Theme.of(context).colorScheme.primaryContainer:null,child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text(d['text'] as String? ?? ''),if(id!=null&&!mine) TextButton.icon(onPressed:()=>call(id:id),icon:const Icon(Icons.videocam),label:const Text('Answer call')),if(mine)Text(docs[i].metadata.hasPendingWrites?'Sending…':'Synced',style:const TextStyle(fontSize:11))]))));});})),
    Padding(padding:const EdgeInsets.all(10),child:Row(children:[Expanded(child:TextField(controller:text,maxLength:1000,decoration:const InputDecoration(hintText:'Private message',counterText:''))),IconButton.filled(onPressed:busy?null:send,icon:const Icon(Icons.send))]))])));
}
