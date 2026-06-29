import 'dart:convert';
import 'dart:io';

Map<String, dynamic> fixture(String name) {
  final file = File('test/fixtures/$name');
  return json.decode(file.readAsStringSync()) as Map<String, dynamic>;
}

List<Map<String, dynamic>> fixtureList(String name) {
  final file = File('test/fixtures/$name');
  final decoded = json.decode(file.readAsStringSync()) as List;
  return decoded.cast<Map<String, dynamic>>();
}
