import Foundation
import CoreGraphics
import ImageIO

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fatalError(message) }
}
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
let day = ISO8601DateFormatter().date(from: "2026-09-01T10:00:00Z")!
let now = day.addingTimeInterval(90 * 86400)
func record(_ index: Int, id: String? = nil, preset: String = "strength", title: String = "筋トレ") -> HabitLog {
    HabitLog(id: id ?? "strength-\(index)", presetID: preset, title: title, completedAt: day.addingTimeInterval(Double(index)*86400))
}
var progress = PochiStrengthProgress()
for index in 0..<30 {
    progress.include(logs: [record(index)], now: now, calendar: calendar)
    let open = PochiRoomTheme.allCases.filter { $0.isOpen(days: progress.dayCount) }.count
    require(progress.dayCount == index+1 && open == 1+(index+1)/7, "Room threshold \(index+1)")
}
progress.include(logs: [record(29, id: "second-same-day", preset: "squats", title: "スクワット")], now: now, calendar: calendar)
require(progress.dayCount == 30, "Different exercises on the same day credit once")
progress.include(logs: [], now: now.addingTimeInterval(365*86400), calendar: calendar)
require(progress.dayCount == 30, "Rest and deletion never remove earned growth")
var shifted = calendar; shifted.timeZone = TimeZone(identifier: "America/Los_Angeles")!
progress.include(logs: (0..<30).map { record($0) }, now: now, calendar: shifted)
require(progress.dayCount == 30, "Revisiting old logs after timezone change cannot award days again")
let recovered = try JSONDecoder().decode(PochiStrengthProgress.self, from: JSONEncoder().encode(progress))
require(recovered == progress, "Growth survives persistence")
var isolated = PochiStrengthProgress()
isolated.include(logs: [record(0,preset:"walk",title:"散歩"), record(1,preset:"exercise",title:"ストレッチ"), record(2,preset:"run",title:"Running"), record(3,preset:"reading",title:"読書"),record(100)], now: now, calendar: calendar)
require(isolated.dayCount == 0, "Walking, running, reading, stretching and future records do not build strength")
for (index,title) in ["筋トレ", "スクワット", "腕立て伏せ", "ダンベル", "Strength training", "Squats", "근력 운동", "力量训练", "力量訓練"].enumerated() {
    isolated.include(logs:[record(index,preset:"custom-\(index)",title:title)], now:now, calendar:calendar)
}
require(isolated.dayCount == 9, "Custom multilingual strength histories migrate")
let together = PochiTogetherRoutine.moves(for: .strength)
require([.pushups,.squats,.dumbbells,.proudPose,.proudWalk].allSatisfy(together.contains), "Every move is available from day one")
let source = CGImageSourceCreateWithURL(URL(fileURLWithPath:"promise_timer/Assets.xcassets/pochiPixelAtlas.imageset/pochi-pixel-atlas.png") as CFURL,nil)!
let shiba = CGImageSourceCreateImageAtIndex(source,0,nil)!
func rgba(_ image: CGImage, _ pose: Int, _ x: Int, _ y: Int) -> [UInt8] {
    let data = Array(image.dataProvider!.data! as Data)
    let offset = (pose/4*32+y)*image.bytesPerRow+(pose%4*32+x)*4
    return Array(data[offset..<offset+4])
}
func frame(_ image: CGImage, _ pose: Int) -> [[UInt8]] {
    let data = Array(image.dataProvider!.data! as Data)
    return (0..<1024).map { i in
        let offset = (pose/4*32+i/32)*image.bytesPerRow+(pose%4*32+i%32)*4
        return Array(data[offset..<offset+4])
    }
}
for breed in PochiBreed.allCases {
    let base = PochiBreedSprites.atlas(for: breed) ?? shiba
    let motion = PochiMotionSprites.atlas(for: breed, base: base)!
    let atlas = PochiTrainingSprites.atlas(base: motion, breed: breed)
    require(atlas.width == 128 && atlas.height == PochiTrainingSprites.rows * 32, "Expanded training atlas")
    let oldBytes = Array(motion.dataProvider!.data! as Data)
    require(Array((atlas.dataProvider!.data! as Data).prefix(oldBytes.count)) == Array(oldBytes), "Everyday poses remain unchanged")
    do {
        let standing = frame(atlas, 3)
        let ground = (0..<32).last(where: { y in (0..<32).contains { standing[y*32+$0][3] > 0 } })!
        for pose in 40..<48 {
            let pixels = frame(atlas, pose)
            let occupied = (0..<1024).filter { pixels[$0][3] > 0 }
            let xs = occupied.map { $0%32 }, ys = occupied.map { $0/32 }
            require(xs.max()!-xs.min()! >= ys.max()!-ys.min()!, "Training keeps a horizontal canine silhouette")
            require(ys.max() == ground, "Paws remain on the floor throughout training")
            // Both front and rear supports are retained, even when lowering.
            require(occupied.contains { $0%32 < 18 && $0/32 >= 26 }, "Front paws stay grounded")
            require(occupied.contains { $0%32 >= 20 && $0/32 >= 26 }, "Rear paws stay grounded")
        }
        require(frame(atlas,40) != frame(atlas,41), "Push-up changes the front stance")
        require(frame(atlas,42) != standing, "Squat changes the hind-leg stance")
        require(frame(atlas,44) != frame(atlas,45), "Toy lifts with the muzzle")
        for pair in [(48,50), (51,52), (48,53), (54,55), (48,56), (56,49), (49,57), (57,50), (47,58), (47,59)] {
            require(frame(atlas,pair.0) != frame(atlas,pair.1), "Exercise phases are distinct for every breed")
        }
        for pose in 48..<60 {
            let pixels = frame(atlas,pose)
            require(pixels.filter { $0[3] > 0 }.count > 120, "New exercise pose is fully drawn")
            let occupied = Set((0..<1024).filter { pixels[$0][3] > 0 })
            var visited: Set<Int> = [occupied.first!]
            var pending = Array(visited)
            while let pixel = pending.popLast() {
                for dy in -1...1 { for dx in -1...1 {
                    let x = pixel%32+dx, y = pixel/32+dy
                    guard (0..<32).contains(x), (0..<32).contains(y) else { continue }
                    let neighbor = y*32+x
                    if occupied.contains(neighbor), visited.insert(neighbor).inserted { pending.append(neighbor) }
                } }
            }
            require(visited == occupied, "No detached paws or head in \(breed) pose \(pose)")
            require(pixels.allSatisfy { $0[3] == 0 || $0[3] == 255 }, "Exercise pixels remain crisp")
        }
        // Slower exercise steps: whole dog, nothing cut off, on its paws.
        for pose in PochiWorkoutPoses.first..<(PochiWorkoutPoses.first+PochiWorkoutPoses.count) {
            let pixels = frame(atlas,pose)
            let occupied = Set((0..<1024).filter { pixels[$0][3] > 0 })
            require(occupied.count > 200, "Workout pose \(pose) is fully drawn for \(breed)")
            require(occupied.map { $0/32 }.max() == ground, "Paws reach the floor in \(breed) pose \(pose)")
            require((0..<32).allSatisfy { pixels[$0][3] == 0 || pixels[$0] == (breed == .pomeranian ? [151,104,58,255] : [66,48,40,255]) }, "Ears stay inside the frame in \(breed) pose \(pose)")
            let xs = occupied.map { $0%32 }, ys = occupied.map { $0/32 }
            require(xs.max()!-xs.min()! > ys.max()!-ys.min()!, "Pochi never stands upright in \(breed) pose \(pose)")
            var visited: Set<Int> = [occupied.first!], pending = Array(visited)
            while let pixel = pending.popLast() {
                for dy in -1...1 { for dx in -1...1 {
                    let x = pixel%32+dx, y = pixel/32+dy
                    guard (0..<32).contains(x), (0..<32).contains(y), occupied.contains(y*32+x) else { continue }
                    if visited.insert(y*32+x).inserted { pending.append(y*32+x) }
                } }
            }
            require(visited == occupied, "No detached parts in \(breed) pose \(pose)")
        }
        for pair in [(60,61),(61,62),(63,64),(64,65),(66,67),(67,68),(69,70),(70,71),
                     (72,73),(73,74),(72,75),(72,76),(72,77),(77,78),(79,80),(81,82),(82,83)] {
            require(frame(atlas,pair.0) != frame(atlas,pair.1), "Every step of a movement is a different drawing")
        }
        for coat in PochiCoat.allCases {
            let colored = coat.applying(to: atlas, breed: breed)
            require(colored.width == 128 && colored.height == PochiTrainingSprites.rows * 32, "All coats preserve geometry")
        }
    }
}
print("PASS: strength-only counting, daily deduplication, a room every 7 days, permanent progress, timezone replay, legacy migration, and exercise art for all breeds/coats")
