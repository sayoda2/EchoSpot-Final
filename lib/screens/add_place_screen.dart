import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/place.dart';
import '../services/community_places_service.dart';

class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key});
  @override State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}
class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _address = TextEditingController(),
    _description = TextEditingController(), _lat = TextEditingController(), _lon = TextEditingController();
  String _category = 'Restaurant';
  bool _busy = false, _consent = false;
  @override void dispose() {
    for (final c in [_name,_address,_description,_lat,_lon]) { c.dispose(); }
    super.dispose();
  }
  void _message(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));
  }
  Future<void> _gps() async {
    setState(() => _busy = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw StateError('Enable GPS');
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm != LocationPermission.always && perm != LocationPermission.whileInUse) throw StateError('Permission denied');
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(
        accuracy:LocationAccuracy.high,timeLimit:Duration(seconds:15)));
      if (!mounted) return;
      _lat.text = p.latitude.toStringAsFixed(5); _lon.text = p.longitude.toStringAsFixed(5);
      setState(() => _consent = false);
    } catch (_) { _message('Could not locate. Enter the public place coordinates manually.'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  String? _coordinate(String? v, double max) {
    final d = double.tryParse(v?.trim() ?? '');
    return d == null || !d.isFinite || d.abs() > max ? 'Enter valid coordinates' : null;
  }
  Future<void> _save() async {
    if (!_form.currentState!.validate() || !_consent) return;
    setState(() => _busy = true);
    try {
      final p = await CommunityPlacesService().add(name:_name.text.trim(),category:_category,
        address:_address.text.trim(),description:_description.text.trim(),
        lat:double.parse(_lat.text.trim()),lon:double.parse(_lon.text.trim()));
      if (mounted) Navigator.pop(context,p);
    } catch (_) { _message('Could not confirm publication. Check internet and Firestore rules.'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title:const Text('Add a public place')),
    body: Form(key:_form,child:ListView(padding:const EdgeInsets.all(20),children:[
      const Text('Share a real public place with other signed-in explorers. Do not share a home address or private location.'),
      const SizedBox(height:16),
      TextFormField(controller:_name,maxLength:120,enabled:!_busy,decoration:const InputDecoration(labelText:'Place name'),validator:(v)=>v==null || v.trim().isEmpty?'Enter a name':null),
      DropdownButtonFormField<String>(initialValue:_category,decoration:const InputDecoration(labelText:'Category'),items:[for(final c in ['Restaurant','Park','Historical','Attraction']) DropdownMenuItem(value:c,child:Text(c))],onChanged:_busy?null:(v){if(v!=null)setState(()=>_category=v);}),
      const SizedBox(height:12),
      TextFormField(controller:_address,maxLength:300,enabled:!_busy,decoration:const InputDecoration(labelText:'Public address'),validator:(v)=>v==null || v.trim().isEmpty?'Enter the public address':null),
      TextFormField(controller:_description,maxLength:1000,maxLines:3,enabled:!_busy,decoration:const InputDecoration(labelText:'Description (optional)')),
      OutlinedButton.icon(onPressed:_busy?null:_gps,icon:const Icon(Icons.my_location),label:const Text('Use GPS only if at the public place')),
      TextFormField(controller:_lat,enabled:!_busy,keyboardType:const TextInputType.numberWithOptions(decimal:true,signed:true),decoration:const InputDecoration(labelText:'Latitude'),validator:(v)=>_coordinate(v,90),onChanged:(_)=>setState(()=>_consent=false)),
      const SizedBox(height:12),
      TextFormField(controller:_lon,enabled:!_busy,keyboardType:const TextInputType.numberWithOptions(decimal:true,signed:true),decoration:const InputDecoration(labelText:'Longitude'),validator:(v)=>_coordinate(v,180),onChanged:(_)=>setState(()=>_consent=false)),
      CheckboxListTile(value:_consent,onChanged:_busy?null:(v)=>setState(()=>_consent=v??false),title:const Text('I confirm these coordinates identify a public place and may be shared.')),
      FilledButton.icon(onPressed:_busy||!_consent?null:_save,icon:const Icon(Icons.add_location_alt),label:const Text('Publish place')),
      if(_busy) const LinearProgressIndicator(),
    ])),
  );
}
