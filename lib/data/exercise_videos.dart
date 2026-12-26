/// Central registry mapping each exercise ID to its demo video source.
///
/// Accepts either:
/// - a bundled local asset path (`'assets/videos/squat.mp4'`), or
/// - a remote HTTPS MP4/HLS URL (`'https://your-host.com/squat.mp4'`).
///
/// Swapping or adding a video is a one-line change here with no UI edits.
/// Leave `null` (or `''`) when no video is ready yet.
const Map<String, String?> kExerciseVideos = {
  // Camera-tracked exercises (4)
  'squat': 'assets/videos/squat.mp4',
  'push_up': 'assets/videos/push_up.mp4',
  'plank': 'assets/videos/plank.mp4',
  'lunges': 'assets/videos/lunges.mp4',

  // Chest
  'diamond_push_up': 'assets/videos/diamond_push_up.mp4',
  'pike_push_up': 'assets/videos/pike_push_up.mp4',
  'shoulder_taps': 'assets/videos/shoulder_taps.mp4',

  // Legs
  'reverse_lunges': 'assets/videos/reverse_lunges.mp4',
  'glute_bridge': 'assets/videos/glute_bridge.mp4',
  'wall_sit': 'assets/videos/wall_sit.mp4',
  'squat_hold': 'assets/videos/squat_hold.mp4',
  'calf_raises': 'assets/videos/calf_raises.mp4',
  'step_ups': 'assets/videos/step_ups.mp4',

  // Core
  'crunches': 'assets/videos/crunches.mp4',
  'leg_raises': 'assets/videos/leg_raises.mp4',
  'russian_twist': 'assets/videos/russian_twist.mp4',
  'bicycle_crunch': 'assets/videos/bicycle_crunch.mp4',
  'superman': 'assets/videos/superman.mp4',
  'bird_dog': 'assets/videos/bird_dog.mp4',
  'dead_bug': 'assets/videos/dead_bug.mp4',
  'side_plank': 'assets/videos/side_plank.mp4',

  // Arms
  'dips_chair': 'assets/videos/dips_chair.mp4',
  'tricep_extensions': 'assets/videos/tricep_extensions.mp4',
  'bicep_curls': 'assets/videos/bicep_curls.mp4',

  // Cardio
  'mountain_climbers': 'assets/videos/mountain_climbers.mp4',
  'burpees': 'assets/videos/burpees.mp4',
  'jumping_jacks': 'assets/videos/jumping_jacks.mp4',
  'high_knees': 'assets/videos/high_knees.mp4',
  'butt_kicks': 'assets/videos/butt_kicks.mp4',
  'skater_jumps': 'assets/videos/skater_jumps.mp4',
  'bear_crawl': 'assets/videos/bear_crawl.mp4',

  // Stretching
  'cobra_stretch': 'assets/videos/cobra_stretch.mp4',
  'child_pose': 'assets/videos/child_pose.mp4',
  'cat_cow': 'assets/videos/cat_cow.mp4',
  'downward_dog': 'assets/videos/downward_dog.mp4',
  'inchworm': 'assets/videos/inchworm.mp4',
};

/// Optional preview thumbnail paths/URLs keyed by exercise ID.
///
/// Accepts either a bundled asset path or an HTTPS image URL.
const Map<String, String?> kExerciseVideoThumbnails = {
  // Camera-tracked exercises (4)
  'squat': 'assets/videos/thumbs/squat.png',
  'push_up': 'assets/videos/thumbs/push_up.png',
  'plank': 'assets/videos/thumbs/plank.png',
  'lunges': 'assets/videos/thumbs/lunges.png',

  // Chest
  'diamond_push_up': 'assets/videos/thumbs/diamond_push_up.png',
  'pike_push_up': 'assets/videos/thumbs/pike_push_up.png',
  'shoulder_taps': 'assets/videos/thumbs/shoulder_taps.png',

  // Legs
  'reverse_lunges': 'assets/videos/thumbs/reverse_lunges.png',
  'glute_bridge': 'assets/videos/thumbs/glute_bridge.png',
  'wall_sit': 'assets/videos/thumbs/wall_sit.png',
  'squat_hold': 'assets/videos/thumbs/squat_hold.png',
  'calf_raises': 'assets/videos/thumbs/calf_raises.png',
  'step_ups': 'assets/videos/thumbs/step_ups.png',

  // Core
  'crunches': 'assets/videos/thumbs/crunches.png',
  'leg_raises': 'assets/videos/thumbs/leg_raises.png',
  'russian_twist': 'assets/videos/thumbs/russian_twist.png',
  'bicycle_crunch': 'assets/videos/thumbs/bicycle_crunch.png',
  'superman': 'assets/videos/thumbs/superman.png',
  'bird_dog': 'assets/videos/thumbs/bird_dog.png',
  'dead_bug': 'assets/videos/thumbs/dead_bug.png',
  'side_plank': 'assets/videos/thumbs/side_plank.png',

  // Arms
  'dips_chair': 'assets/videos/thumbs/dips_chair.png',
  'tricep_extensions': 'assets/videos/thumbs/tricep_extensions.png',
  'bicep_curls': 'assets/videos/thumbs/bicep_curls.png',

  // Cardio
  'mountain_climbers': 'assets/videos/thumbs/mountain_climbers.png',
  'burpees': 'assets/videos/thumbs/burpees.png',
  'jumping_jacks': 'assets/videos/thumbs/jumping_jacks.png',
  'high_knees': 'assets/videos/thumbs/high_knees.png',
  'butt_kicks': 'assets/videos/thumbs/butt_kicks.png',
  'skater_jumps': 'assets/videos/thumbs/skater_jumps.png',
  'bear_crawl': 'assets/videos/thumbs/bear_crawl.png',

  // Stretching
  'cobra_stretch': 'assets/videos/thumbs/cobra_stretch.png',
  'child_pose': 'assets/videos/thumbs/child_pose.png',
  'cat_cow': 'assets/videos/thumbs/cat_cow.png',
  'downward_dog': 'assets/videos/thumbs/downward_dog.png',
  'inchworm': 'assets/videos/thumbs/inchworm.png',
};

/// Returns the trimmed non-empty video URL/asset path configured for
/// [exerciseId], or `null` if none is set yet.
String? exerciseVideoUrlFor(String exerciseId) {
  final raw = kExerciseVideos[exerciseId]?.trim();
  return (raw == null || raw.isEmpty) ? null : raw;
}

/// Returns the trimmed non-empty thumbnail URL/asset path configured for
/// [exerciseId], or `null` if none is set yet.
String? exerciseVideoThumbnailUrlFor(String exerciseId) {
  final raw = kExerciseVideoThumbnails[exerciseId]?.trim();
  return (raw == null || raw.isEmpty) ? null : raw;
}
