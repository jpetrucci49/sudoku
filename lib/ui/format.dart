/// Formats a game time as `m:ss`, or `h:mm:ss` from one hour on.
String formatElapsed(Duration elapsed) {
  final seconds = elapsed.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (elapsed.inHours == 0) return '${elapsed.inMinutes}:$seconds';
  final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');
  return '${elapsed.inHours}:$minutes:$seconds';
}
