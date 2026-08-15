import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  print('Initializing Supabase...');
  await Supabase.initialize(
    url: 'https://heggnetpnzlwsujxijnj.supabase.co',
    anonKey: 'sb_publishable_94sc-gcVJYctrhp_JRqL1A_RFmoQSv2',
  );
  
  final client = Supabase.instance.client;
  print('Fetching all institutional announcements...');
  try {
    final allRes = await client.from('annonces_institutionnelles').select('*');
    print('\n--- ALL ANNOUNCEMENTS (${allRes.length}) ---');
    for (var a in allRes) {
      print('ID: ${a['id']}');
      print('Titre: ${a['titre']}');
      print('Institution: ${a['institution_nom']}');
      print('Is Active: ${a['is_active']} (type: ${a['is_active']?.runtimeType})');
      print('Is Approved: ${a['is_approved']} (type: ${a['is_approved']?.runtimeType})');
      print('Date Debut: ${a['date_debut']}');
      print('Date Fin: ${a['date_fin']}');
      print('Created At: ${a['created_at']}');
      print('-----------------------------');
    }

    final now = DateTime.now().toUtc().toIso8601String();
    print('\nDateTime.now().toUtc().toIso8601String() = $now');
    
    final activeRes = await client
        .from('annonces_institutionnelles')
        .select('*')
        .eq('is_active', true)
        .eq('is_approved', true)
        .lte('date_debut', now)
        .gte('date_fin', now);
        
    print('\n--- ACTIVE ANNOUNCEMENTS (${activeRes.length}) ---');
    for (var a in activeRes) {
      print('ID: ${a['id']} - ${a['titre']} (${a['institution_nom']})');
    }
  } catch (e) {
    print('Error: $e');
  }
}
