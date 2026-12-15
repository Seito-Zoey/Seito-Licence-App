import 'package:equatable/equatable.dart';

class Staff extends Equatable {
  const Staff({
    required this.staffId,
    required this.name,
    required this.nameEn,
    required this.position,
    required this.initials,
  });

  final String staffId;
  final String name;
  final String nameEn;
  final String position;
  final String initials;

  @override
  List<Object?> get props => [staffId, name, nameEn, position, initials];
}
