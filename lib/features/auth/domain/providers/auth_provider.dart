import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';

class AuthNotifier extends Notifier<UserProfile?> {
  @override
  UserProfile? build() {
    // Default initial state is null (unauthenticated) to test login route guards
    return null;
  }

  void loginAsMusicDirector() {
    state = const UserProfile(
      id: 'user_md_01',
      name: 'Pastor Alex',
      email: 'alex@church.org',
      roles: {
        TeamRole.musicDirector,
        TeamRole.worshipLeader,
        TeamRole.acousticGuitarist,
      },
      profileImageUrl:
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=300',
    );
  }

  void loginAsWorshipLeader() {
    state = const UserProfile(
      id: 'user_wl_02',
      name: 'Sarah Smith',
      email: 'sarah@church.org',
      roles: {
        TeamRole.worshipLeader,
        TeamRole.singer,
      },
      profileImageUrl:
          'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&q=80&w=300',
    );
  }

  void loginAsStandardMember() {
    state = const UserProfile(
      id: 'user_std_03',
      name: 'David Lee',
      email: 'david@church.org',
      roles: {
        TeamRole.drummer,
      },
      profileImageUrl:
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&q=80&w=300',
    );
  }

  void logout() {
    state = null;
  }
}

final authProvider = NotifierProvider<AuthNotifier, UserProfile?>(AuthNotifier.new);
