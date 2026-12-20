/// All 33 body pose landmarks matching ML Kit / MediaPipe Pose.
enum PoseJoint {
  nose,
  leftEyeInner,
  leftEye,
  leftEyeOuter,
  rightEyeInner,
  rightEye,
  rightEyeOuter,
  leftEar,
  rightEar,
  leftMouth,
  rightMouth,
  leftShoulder,
  rightShoulder,
  leftElbow,
  rightElbow,
  leftWrist,
  rightWrist,
  leftPinky,
  rightPinky,
  leftIndex,
  rightIndex,
  leftThumb,
  rightThumb,
  leftHip,
  rightHip,
  leftKnee,
  rightKnee,
  leftAnkle,
  rightAnkle,
  leftHeel,
  rightHeel,
  leftFootIndex,
  rightFootIndex,
}

/// Anatomical bone connections used when rendering the skeleton overlay.
const List<(PoseJoint, PoseJoint)> poseSkeletonConnections = [
  // Torso
  (PoseJoint.leftShoulder, PoseJoint.rightShoulder),
  (PoseJoint.leftHip, PoseJoint.rightHip),
  (PoseJoint.leftShoulder, PoseJoint.leftHip),
  (PoseJoint.rightShoulder, PoseJoint.rightHip),

  // Left arm
  (PoseJoint.leftShoulder, PoseJoint.leftElbow),
  (PoseJoint.leftElbow, PoseJoint.leftWrist),
  (PoseJoint.leftWrist, PoseJoint.leftThumb),
  (PoseJoint.leftWrist, PoseJoint.leftIndex),
  (PoseJoint.leftWrist, PoseJoint.leftPinky),
  (PoseJoint.leftIndex, PoseJoint.leftPinky),

  // Right arm
  (PoseJoint.rightShoulder, PoseJoint.rightElbow),
  (PoseJoint.rightElbow, PoseJoint.rightWrist),
  (PoseJoint.rightWrist, PoseJoint.rightThumb),
  (PoseJoint.rightWrist, PoseJoint.rightIndex),
  (PoseJoint.rightWrist, PoseJoint.rightPinky),
  (PoseJoint.rightIndex, PoseJoint.rightPinky),

  // Left leg
  (PoseJoint.leftHip, PoseJoint.leftKnee),
  (PoseJoint.leftKnee, PoseJoint.leftAnkle),
  (PoseJoint.leftAnkle, PoseJoint.leftHeel),
  (PoseJoint.leftHeel, PoseJoint.leftFootIndex),
  (PoseJoint.leftAnkle, PoseJoint.leftFootIndex),

  // Right leg
  (PoseJoint.rightHip, PoseJoint.rightKnee),
  (PoseJoint.rightKnee, PoseJoint.rightAnkle),
  (PoseJoint.rightAnkle, PoseJoint.rightHeel),
  (PoseJoint.rightHeel, PoseJoint.rightFootIndex),
  (PoseJoint.rightAnkle, PoseJoint.rightFootIndex),

  // Face contour
  (PoseJoint.nose, PoseJoint.leftEyeInner),
  (PoseJoint.leftEyeInner, PoseJoint.leftEye),
  (PoseJoint.leftEye, PoseJoint.leftEyeOuter),
  (PoseJoint.leftEyeOuter, PoseJoint.leftEar),
  (PoseJoint.nose, PoseJoint.rightEyeInner),
  (PoseJoint.rightEyeInner, PoseJoint.rightEye),
  (PoseJoint.rightEye, PoseJoint.rightEyeOuter),
  (PoseJoint.rightEyeOuter, PoseJoint.rightEar),
  (PoseJoint.leftMouth, PoseJoint.rightMouth),
];
