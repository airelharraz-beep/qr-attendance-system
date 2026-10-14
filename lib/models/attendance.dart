class Attendance {
  const Attendance({
    this.id,
    required this.employeeId,
    required this.fullName,
    required this.department,
    required this.position,
    required this.date,
    required this.time,
    required this.eventType,
    required this.programTitle,
  });

  final int? id;
  final String employeeId;
  final String fullName;
  final String department;
  final String position;
  final String date;
  final String time;
  final String eventType;
  final String programTitle;

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'employeeId': employeeId,
      'fullName': fullName,
      'department': department,
      'position': position,
      'date': date,
      'time': time,
      'eventType': eventType,
      'program_title': programTitle,
    };
  }

  factory Attendance.fromMap(Map<String, dynamic> map) {
    return Attendance(
      id: map['id'] as int?,
      employeeId: map['employeeId'] as String,
      fullName: map['fullName'] as String,
      department: map['department'] as String,
      position: map['position'] as String,
      date: map['date'] as String,
      time: map['time'] as String,
      eventType: (map['eventType'] ?? map['status'] ?? 'CHECK IN') as String,
      programTitle: (map['program_title'] ?? '') as String,
    );
  }
}
