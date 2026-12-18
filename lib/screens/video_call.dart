import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../services/private_service.dart';

class VideoCall extends StatefulWidget {
  const VideoCall({super.key,required this.roomId,this.callId});
  final String roomId; final String? callId;
  @override State<VideoCall> createState()=>_VideoCallState();
}
class _VideoCallState extends State<VideoCall>{
  final local=RTCVideoRenderer(), remote=RTCVideoRenderer();
  MediaStream? media; RTCPeerConnection? pc;
  StreamSubscription? stateSub, iceSub;
  late final ref=widget.callId==null?PrivateService.room(widget.roomId).collection('calls').doc():PrivateService.room(widget.roomId).collection('calls').doc(widget.callId);
  bool get caller=>widget.callId==null;
  bool ready=false, stopped=false, remoteSet=false, muted=false, camera=true, created=false;
  String status='Preparing camera and microphone…';
  final pending=<RTCIceCandidate>[]; final outgoing=<RTCIceCandidate>[];
  Future<void> serial=Future.value();
  void show(String s){if(mounted&&!stopped)setState(()=>status=s);}
  @override void initState(){super.initState();unawaited(start());}
  Future<void> pushIce(RTCIceCandidate c) async {if(stopped)return;try{await ref.collection('ice').add({'sender':PrivateService.uid,'candidate':c.candidate,'sdpMid':c.sdpMid,'sdpMLineIndex':c.sdpMLineIndex});}catch(_){show('Network signaling unavailable');}}
  Future<void> setRemote(Map raw) async {if(remoteSet||stopped)return;await pc!.setRemoteDescription(RTCSessionDescription(raw['sdp'] as String,raw['type'] as String));remoteSet=true;for(final c in pending){await pc!.addCandidate(c);}pending.clear();}
  void enqueue(Future<void> Function() f){serial=serial.then((_)async{if(!stopped)await f();}).catchError((Object e){show('Connection error. End the call and retry.');});}
  Future<void> start() async {
    try{
      await local.initialize();await remote.initialize();if(stopped)return;
      if(!caller){final d=await ref.get();if(!d.exists||d.data()?['status']!='ringing'||d.data()?['caller']==PrivateService.uid){show('This invitation is no longer available.');return;}created=true;}
      media=await navigator.mediaDevices.getUserMedia({'audio':true,'video':{'facingMode':'user'}});if(stopped){for(final t in media!.getTracks()){await t.stop();}await media!.dispose();return;}
      local.srcObject=media;
      pc=await createPeerConnection({'iceServers':[{'urls':'stun:stun.l.google.com:19302'}],'sdpSemantics':'unified-plan'});if(stopped){await pc!.close();return;}
      for(final t in media!.getTracks()){await pc!.addTrack(t,media!);}
      pc!.onTrack=(e){if(!stopped&&e.streams.isNotEmpty){remote.srcObject=e.streams.first;show('Connected');}};
      pc!.onIceCandidate=(c){if(stopped||c.candidate==null)return;if(!created){outgoing.add(c);}else{unawaited(pushIce(c));}};
      pc!.onConnectionState=(s){if(s==RTCPeerConnectionState.RTCPeerConnectionStateConnected)show('Connected');if(s==RTCPeerConnectionState.RTCPeerConnectionStateFailed)show('Connection failed. Try another network.');};
      if(caller){final offer=await pc!.createOffer();await pc!.setLocalDescription(offer);await ref.set({'caller':PrivateService.uid,'offer':{'sdp':offer.sdp,'type':offer.type},'status':'ringing','createdAt':FieldValue.serverTimestamp()});created=true;for(final c in outgoing){unawaited(pushIce(c));}outgoing.clear();await PrivateService.send(widget.roomId,'Video call invitation',callId:ref.id);show('Calling… waiting for answer');}
      else {final d=await ref.get();await setRemote(d.data()!['offer'] as Map);final answer=await pc!.createAnswer();await pc!.setLocalDescription(answer);await PrivateService.db.runTransaction((t)async{final current=await t.get(ref);if(current.data()?['status']!='ringing')throw StateError('Call ended');t.update(ref,{'answer':{'sdp':answer.sdp,'type':answer.type},'status':'accepted'});});show('Connecting…');}
      if(stopped)return;
      stateSub=ref.snapshots().listen((d){final data=d.data();if(data==null||data['status']=='ended'){unawaited(end(write:false));return;}if(caller&&data['answer'] is Map){enqueue(()=>setRemote(data['answer'] as Map));}},onError:(Object e){show('Call signaling unavailable');});
      iceSub=ref.collection('ice').limit(200).snapshots().listen((s){for(final ch in s.docChanges){final d=ch.doc.data();if(ch.type!=DocumentChangeType.added||d==null||d['sender']==PrivateService.uid)continue;final c=RTCIceCandidate(d['candidate'] as String?,d['sdpMid'] as String?,(d['sdpMLineIndex'] as num?)?.toInt());enqueue(()async{if(remoteSet){await pc!.addCandidate(c);}else{pending.add(c);}});}},onError:(Object e){show('ICE signaling unavailable');});
      if(mounted&&!stopped)setState(()=>ready=true);
    }catch(_){show('Call could not start. Check permissions, connection and rules.');}
  }
  Future<void> end({bool write=true}) async {if(stopped)return;stopped=true; if(mounted)setState(()=>status='Call ended');if(write&&created){unawaited(ref.update({'status':'ended'}).catchError((Object _){}));}await stateSub?.cancel();await iceSub?.cancel();for(final t in media?.getTracks()??<MediaStreamTrack>[]){await t.stop();}local.srcObject=null;remote.srcObject=null;await pc?.close();await media?.dispose();if(mounted)Navigator.of(context).pop();}
  @override void dispose(){if(!stopped){stopped=true;if(created)unawaited(ref.update({'status':'ended'}).catchError((Object _){}));unawaited(stateSub?.cancel()??Future<void>.value());unawaited(iceSub?.cancel()??Future<void>.value());for(final t in media?.getTracks()??<MediaStreamTrack>[]){unawaited(t.stop());}unawaited(pc?.close()??Future<void>.value());unawaited(media?.dispose()??Future<void>.value());}unawaited(local.dispose());unawaited(remote.dispose());super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Video call')),body:SafeArea(child:Column(children:[Expanded(child:Stack(fit:StackFit.expand,children:[Container(color:Colors.black,child:ready?RTCVideoView(remote,objectFit:RTCVideoViewObjectFit.RTCVideoViewObjectFitContain):const Center(child:CircularProgressIndicator())),if(ready)Positioned(top:12,right:12,width:110,height:155,child:RTCVideoView(local,mirror:true)),Align(alignment:Alignment.bottomCenter,child:Padding(padding:const EdgeInsets.all(12),child:Text(status,style:const TextStyle(color:Colors.white,backgroundColor:Colors.black))))])),Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[IconButton(onPressed:!ready?null:(){setState(()=>muted=!muted);for(final t in media!.getAudioTracks()){t.enabled=!muted;}},icon:Icon(muted?Icons.mic_off:Icons.mic)),IconButton(onPressed:!ready?null:(){setState(()=>camera=!camera);for(final t in media!.getVideoTracks()){t.enabled=camera;}},icon:Icon(camera?Icons.videocam:Icons.videocam_off)),IconButton.filled(style:IconButton.styleFrom(backgroundColor:Colors.red),onPressed:()=>end(),icon:const Icon(Icons.call_end))]),const SizedBox(height:16)])));
}
