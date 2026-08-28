import 'package:flutter/foundation.dart';

@immutable
class TeamRole {
  final String id;
  final String name;
  final String displayName;
  final String category;
  final bool isCustom;

  const TeamRole({
    this.id = '',
    required this.name,
    required this.displayName,
    this.category = 'general',
    this.isCustom = false,
  });

  // Standard predefined static const instances
  static const pastor = TeamRole(name: 'pastor', displayName: 'Pastor');
  static const musicDirector = TeamRole(name: 'music_director', displayName: 'Music Director');
  static const worshipLeader = TeamRole(name: 'worship_leader', displayName: 'Worship Leader');
  static const singer = TeamRole(name: 'singer', displayName: 'Singer');
  static const backUpSingers = TeamRole(name: 'back_up_singers', displayName: 'Back-up Singers');
  static const drummer = TeamRole(name: 'drummer', displayName: 'Drummer');
  static const acousticGuitarist = TeamRole(name: 'acoustic_guitarist', displayName: 'Acoustic Guitarist');
  static const electricGuitarist = TeamRole(name: 'electric_guitarist', displayName: 'Electric Guitarist');
  static const leadGuitarist = TeamRole(name: 'lead_guitarist', displayName: 'Lead Guitarist');
  static const rhythmGuitarist = TeamRole(name: 'rhythm_guitarist', displayName: 'Rhythm Guitarist');
  static const bassist = TeamRole(name: 'bassist', displayName: 'Bassist');
  static const keyboardist = TeamRole(name: 'keyboardist', displayName: 'Keyboardist');
  static const emcee = TeamRole(name: 'emcee', displayName: 'Emcee');
  static const mediaOperator = TeamRole(name: 'media_operator', displayName: 'Media Operator');
  static const challengeAndOffering = TeamRole(name: 'challenge_and_offering', displayName: 'Challenge and Offering');
  static const member = TeamRole(name: 'member', displayName: 'Member');
  static const offertoryPresentation = TeamRole(name: 'offertory_presentation', displayName: 'Offertory Presentation');

  static const List<TeamRole> values = [
    acousticGuitarist,
    backUpSingers,
    bassist,
    challengeAndOffering,
    drummer,
    electricGuitarist,
    emcee,
    keyboardist,
    leadGuitarist,
    mediaOperator,
    member,
    musicDirector,
    offertoryPresentation,
    pastor,
    rhythmGuitarist,
    singer,
    worshipLeader,
  ];

  bool get isDepartmental => this == TeamRole.offertoryPresentation;
  bool get isSingerSubset =>
      this == TeamRole.singer || this == TeamRole.worshipLeader || this == TeamRole.backUpSingers;

  factory TeamRole.fromJson(Map<String, dynamic> json) {
    final rawName = json['name']?.toString() ?? '';
    final rawDisplayName = json['display_name']?.toString() ?? json['displayName']?.toString();
    final rawCategory = json['category']?.toString() ?? 'general';
    final isCustom = json['is_custom'] == true || json['isCustom'] == true;
    final id = json['id']?.toString() ?? '';

    final matched = fromString(rawName);
    if (matched != null && !matched.isCustom) {
      return TeamRole(
        id: id.isNotEmpty ? id : matched.id,
        name: matched.name,
        displayName: rawDisplayName ?? matched.displayName,
        category: rawCategory,
        isCustom: isCustom,
      );
    }

    final formattedDisplayName = rawDisplayName ?? _toTitleCase(rawName);
    return TeamRole(
      id: id,
      name: rawName,
      displayName: formattedDisplayName,
      category: rawCategory,
      isCustom: isCustom,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id.isNotEmpty) 'id': id,
      'name': name,
      'display_name': displayName,
      'category': category,
      'is_custom': isCustom,
    };
  }

  static TeamRole? fromString(String? roleName) {
    if (roleName == null || roleName.trim().isEmpty) return null;
    final clean = roleName.replaceAll(' ', '').replaceAll('_', '').replaceAll('&', 'and').toLowerCase();
    for (final role in values) {
      if (role.name.replaceAll('_', '').toLowerCase() == clean ||
          role.displayName.replaceAll(' ', '').replaceAll('&', 'and').toLowerCase() == clean) {
        return role;
      }
    }
    if (clean == 'backupsingers' || clean == 'backupsinger' || clean == 'backupvocal' || clean == 'backups') {
      return TeamRole.backUpSingers;
    }
    if (clean == 'guitarist' || clean == 'electricguitar') return TeamRole.electricGuitarist;
    if (clean == 'leadguitar') return TeamRole.leadGuitarist;
    if (clean == 'rhythmguitar') return TeamRole.rhythmGuitarist;
    if (clean == 'acousticguitar') return TeamRole.acousticGuitarist;
    if (clean == 'songleader') return TeamRole.worshipLeader;
    if (clean == 'vocal' || clean == 'vocals') return TeamRole.singer;
    if (clean == 'media' || clean == 'mediaop') return TeamRole.mediaOperator;
    if (clean == 'offering' || clean == 'challengeoffering' || clean == 'challengeandoffering') {
      return TeamRole.challengeAndOffering;
    }
    if (clean == 'offertory' || clean == 'offertorydept') return TeamRole.offertoryPresentation;
    if (clean == 'mc' || clean == 'host') return TeamRole.emcee;

    // Custom role fallback
    final formattedName = roleName.trim().toLowerCase().replaceAll(' ', '_');
    final formattedDisplayName = _toTitleCase(roleName.trim());
    return TeamRole(
      name: formattedName,
      displayName: formattedDisplayName,
      isCustom: true,
    );
  }

  static String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(RegExp(r'[\s_]+')).map((w) {
      if (w.isEmpty) return '';
      return w[0].toUpperCase() + w.substring(1).toLowerCase();
    }).join(' ');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TeamRole &&
          other.name.replaceAll('_', '').toLowerCase() == name.replaceAll('_', '').toLowerCase());

  @override
  int get hashCode => name.replaceAll('_', '').toLowerCase().hashCode;

  @override
  String toString() => displayName;
}

/// Departments for Offertory Presentation
class ChurchDepartment {
  static const String youth = "Youth Department";
  static const String mens = "Men's Department";
  static const String womens = "Women's Department";
  static const String youngAdults = "Young-Adult's Department";

  static const List<String> all = [
    youth,
    mens,
    womens,
    youngAdults,
  ];
}
