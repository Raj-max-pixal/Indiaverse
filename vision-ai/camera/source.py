"""Webcam capture on its own thread, always serving the newest frame, with automatic reconnect."""
import sys
import threading
import time

import cv2


class Camera:
    def __init__(self, index=0, video=None):
        self.index, self.video = index, video
        self.status = "Starting camera…"
        self._frame, self._id, self._seen = None, 0, 0
        self._lock, self._stop = threading.Lock(), threading.Event()
        self.finished = False
        self._t = threading.Thread(target=self._run, daemon=True)
        self._t.start()

    def _open(self):
        if self.video:
            return cv2.VideoCapture(self.video)
        cap = cv2.VideoCapture(self.index, cv2.CAP_DSHOW if sys.platform == "win32" else cv2.CAP_ANY)
        cap.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
        cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
        cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
        return cap

    def _run(self):
        while not self._stop.is_set():
            cap = self._open()
            if not cap.isOpened():
                cap.release()
                self.status = f"Camera {self.index + 1} not found or in use by another app. Retrying…"
                self._stop.wait(2)
                continue
            bad, period = 0, 1 / (cap.get(cv2.CAP_PROP_FPS) or 30) if self.video else 0
            due = time.monotonic()
            while not self._stop.is_set() and bad < 15:
                ok, f = cap.read()
                if not ok:
                    if self.video:
                        self.finished = True
                        break
                    bad += 1
                    time.sleep(.03)
                    continue
                bad = 0
                self.status = "Camera on. Processing on this PC only."
                with self._lock:
                    self._frame, self._id = f, self._id + 1
                if period:
                    due += period
                    time.sleep(max(0, due - time.monotonic()))
            cap.release()
            if self.finished:
                return
            self.status = "Webcam disconnected. Reconnecting…"
            self._stop.wait(1)

    def read(self):
        """Newest unseen frame or None."""
        with self._lock:
            if self._id == self._seen:
                return None
            self._seen = self._id
            return self._frame

    def close(self):
        self._stop.set()
        self._t.join(3)
