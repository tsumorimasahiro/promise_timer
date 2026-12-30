#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p .build/RoomRegression
# Run the production value types without linking UIKit or notification services.
{
    echo 'import Foundation'
    echo 'import CoreGraphics'
    sed -n '/^struct WorkoutReminder:/,/^}/p' promise_timer/WorkoutReminder.swift
    sed '/^import/d' promise_timer/PochiRoomTheme.swift promise_timer/PochiRoomScenes.swift promise_timer/PochiTesterAccess.swift
    cat Tests/RoomRegression/checks.swift
} > .build/RoomRegression/main.swift
swift -module-cache-path .build/RoomRegression/Modules .build/RoomRegression/main.swift
