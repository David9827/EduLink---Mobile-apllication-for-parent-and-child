class Robot {
  const Robot({
    required this.id,
    required this.name,
    required this.status,
    required this.avatarUrl,
    required this.battery,
    required this.location,
  });

  final String id;
  final String name;
  final String status;
  final String avatarUrl;
  final int? battery;
  final String? location;

  factory Robot.fromJson(Map<String, dynamic> json) {
    String _pickString(List<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value is String && value.trim().isNotEmpty) {
          return value;
        }
      }
      return '';
    }

    int? _pickInt(List<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value is int) return value;
        if (value is String) return int.tryParse(value);
      }
      return null;
    }

    return Robot(
      id: _pickString(['id', 'robotId']),
      name: _pickString(['name', 'robotName', 'displayName', 'title']),
      status: _pickString(['status', 'state']) != '' ? _pickString(['status', 'state']) : 'UNKNOWN',
      avatarUrl: _pickString(['imgUrl', 'avatarUrl', 'imageUrl', 'photoUrl']),
      battery: _pickInt(['battery', 'batteryLevel', 'power']),
      location: _pickString(['location', 'room', 'area']),
    );
  }
}
