/// A workshop shares the mechanic review channel, independent of active role.
enum ReviewTargetProfile {
  store,
  mechanic;

  String get value => this == store ? 'STORE' : 'MECHANIC';
  static ReviewTargetProfile? parse(String? value) => switch (value) {
        'STORE' => store,
        'MECHANIC' => mechanic,
        _ => null,
      };
}
