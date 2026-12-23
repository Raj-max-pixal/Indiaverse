# Known issues and limits

- Frame rate has not been measured on real hardware. The build machine has no GPU.
- The Windows build was tested under Wine, not on a real Windows PC.
- Gestures were tuned on film of the game's own characters. No real person or webcam has been tested, so expect to adjust sensitivity.
- MediaPipe's network check was done on the Linux build. The Windows files were only searched for the logging address.
- The exe is not code-signed, so Windows SmartScreen may warn.
- One webcam judges depth poorly: punches straight at the camera are the least certain gesture.
- Shop interiors, most doors and swimming are not implemented. Goods in shops are simple boxes.
- The style is stylised, not photorealistic.
