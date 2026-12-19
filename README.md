
# AZRA Gesture Control

Gesture-based music and volume control tweak for jailbroken iOS devices.

## Project Overview

AZRA Gesture Control is an independent jailbreak tweak inspired by BMW Gesture Control.

It allows users to control music playback and system volume using hand gestures detected by the front camera.

## Target Device

- Device: iPhone 7 Plus
- Processor: Apple A10 Fusion
- iOS: 15.8.8
- Jailbreak: Dopamine
- Package: Rootless
- Architecture: ARM64

## Planned Features

- Front camera hand tracking
- Clockwise finger rotation: Volume Up
- Counterclockwise finger rotation: Volume Down
- Hand movement: Next / Previous Track
- Open palm: Play / Pause
- Support for system-wide media playback

## Control Center Integration

A dedicated Control Center toggle will enable or disable Gesture Control.

Camera activation logic:

- Toggle OFF: Camera disabled.
- Toggle ON + music playing: Camera enabled.
- Music paused or stopped: Camera disabled.
- Screen locked: Camera disabled.

## Technology Stack

- Objective-C
- Logos
- Theos
- AVFoundation
- Vision
- UIKit
- MediaRemote
- CCSupport

## Build

The project uses Theos with Rootless packaging.

```bash
make package
```

## Project Status

Early development.

## License

MIT License.
