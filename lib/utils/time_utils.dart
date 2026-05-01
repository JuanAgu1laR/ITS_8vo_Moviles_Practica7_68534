class TimeUtils {
  static String getTimeUntil(DateTime targetTime) {
    final now = DateTime.now();
    var difference = targetTime.difference(now);
    
    if (difference.isNegative) {
      return 'menos de 1 minuto';
    }
    
    final hours = difference.inHours;
    final minutes = difference.inMinutes % 60;
    
    if (hours == 0 && minutes == 0) {
      return 'menos de 1 minuto';
    }
    
    String result = '';
    if (hours > 0) {
      result += '$hours hora${hours == 1 ? '' : 's'}';
    }
    if (minutes > 0) {
      if (result.isNotEmpty) result += ' y ';
      result += '$minutes minuto${minutes == 1 ? '' : 's'}';
    }
    return result;
  }
}
