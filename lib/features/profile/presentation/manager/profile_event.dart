part of 'profile_bloc.dart';

class ProfileEvent {}

class UpdateProfile extends ProfileEvent {}

class ChangeProfileImage extends ProfileEvent {
  final XFile? file;

  ChangeProfileImage({required this.file});
}
