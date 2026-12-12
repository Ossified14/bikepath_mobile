const Map<String, String> _difficultyLabels = {
  'easy': 'Mudah',
  'medium': 'Sedang',
  'hard': 'Sulit',
};

const Map<String, String> _reportStatusLabels = {
  'pending': 'Menunggu',
  'verified': 'Terverifikasi',
  'rejected': 'Ditolak',
};

const List<String> _monthsId = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String getDifficultyLabel(String? difficulty) {
  if (difficulty == null || difficulty.isEmpty) return '-';
  return _difficultyLabels[difficulty] ?? difficulty;
}

String getReportStatusLabel(String? status) {
  if (status == null || status.isEmpty) return '-';
  return _reportStatusLabels[status] ?? status;
}

String formatDistanceKm(double distance) {
  return '${distance.toStringAsFixed(2)} km';
}

String formatDateId(String? isoString) {
  if (isoString == null || isoString.isEmpty) return '-';
  final parsed = DateTime.tryParse(isoString)?.toLocal();
  if (parsed == null) return '-';
  final day = parsed.day;
  final month = _monthsId[parsed.month - 1];
  final year = parsed.year;
  final hour = parsed.hour.toString().padLeft(2, '0');
  final minute = parsed.minute.toString().padLeft(2, '0');
  return '$day $month $year, $hour:$minute';
}
