"""MediaPipe Tasks wrapper: body, optional hands, optional face. Offline: models ship with the game."""
from pathlib import Path

import cv2
import mediapipe as mp
import numpy as np
from mediapipe.tasks.python import BaseOptions, vision

MODELS = Path(__file__).resolve().parent.parent / "models"
BONES = [(11, 12), (11, 13), (13, 15), (12, 14), (14, 16), (11, 23), (12, 24), (23, 24), (23, 25), (24, 26), (25, 27), (26, 28)]


def _base(name):
    return BaseOptions(model_asset_buffer=(MODELS / name).read_bytes())  # a buffer avoids non-ASCII path problems on Windows


class Tracker:
    def __init__(self, hands=True, face=False, confidence=.5):
        mode = vision.RunningMode.VIDEO
        self.pose = vision.PoseLandmarker.create_from_options(vision.PoseLandmarkerOptions(
            base_options=_base("pose_landmarker_lite.task"), running_mode=mode, num_poses=1,
            min_pose_detection_confidence=confidence, min_pose_presence_confidence=confidence, min_tracking_confidence=confidence))
        self.hands = vision.HandLandmarker.create_from_options(vision.HandLandmarkerOptions(
            base_options=_base("hand_landmarker.task"), running_mode=mode, num_hands=2)) if hands else None
        self.face = vision.FaceLandmarker.create_from_options(vision.FaceLandmarkerOptions(
            base_options=_base("face_landmarker.task"), running_mode=mode, num_faces=1)) if face else None
        self.n, self._t, self._hands, self._face = 0, 0, [], None

    def process(self, bgr, t_ms):
        t_ms = self._t = max(int(t_ms), self._t + 1)  # MediaPipe needs strictly increasing timestamps
        self.n += 1
        h, w = bgr.shape[:2]
        im = mp.Image(image_format=mp.ImageFormat.SRGB, data=cv2.cvtColor(bgr, cv2.COLOR_BGR2RGB))
        r = self.pose.detect_for_video(im, t_ms)
        if self.hands and self.n % 2 == 0:  # hands and face run on alternate frames to save CPU
            q = self.hands.detect_for_video(im, t_ms)
            self._hands = [np.array([(p.x * w / h, p.y) for p in l]) for l in q.hand_landmarks]
        if self.face and self.n % 2 == 1:
            self._face = len(self.face.detect_for_video(im, t_ms).face_landmarks) > 0
        out = {"aspect": w / h, "hands": self._hands if self.hands else None, "face": self._face if self.face else None}
        if r.pose_landmarks:
            p, q = r.pose_landmarks[0], r.pose_world_landmarks[0]
            out["img"] = np.array([(a.x * w / h, a.y) for a in p])
            out["world"] = np.array([(a.x, -a.y, -a.z) for a in q])  # x = player's left, y up, z towards the camera
            out["vis"] = np.array([a.visibility if a.visibility is not None else 0. for a in p])
        return out

    def close(self):
        for m in (self.pose, self.hands, self.face):
            if m:
                m.close()


def draw(bgr, track, active, width=320):
    """Mirrored preview with the skeleton on top."""
    h = int(bgr.shape[0] * width / bgr.shape[1])
    im = cv2.resize(bgr, (width, h))
    if "img" in track:
        p, ok = (track["img"] * h).astype(int), track["vis"] > .5
        for a, b in BONES:
            if ok[a] and ok[b]:
                cv2.line(im, tuple(map(int, p[a])), tuple(map(int, p[b])), (31, 184, 255), 3, cv2.LINE_AA)
        for i in (0, 11, 12, 13, 14, 15, 16):
            if ok[i]:
                cv2.circle(im, tuple(map(int, p[i])), 4, (45, 67, 228), -1, cv2.LINE_AA)
    im = cv2.flip(im, 1)
    if active:
        cv2.putText(im, active, (8, h - 10), cv2.FONT_HERSHEY_SIMPLEX, .6, (0, 0, 0), 4, cv2.LINE_AA)
        cv2.putText(im, active, (8, h - 10), cv2.FONT_HERSHEY_SIMPLEX, .6, (31, 184, 255), 1, cv2.LINE_AA)
    return cv2.imencode(".jpg", im, [cv2.IMWRITE_JPEG_QUALITY, 65])[1].tobytes()
