var cal = Calendar(identifier:.gregorian)
cal.timeZone = TimeZone(identifier:"Asia/Tokyo")!
let now = ISO8601DateFormatter().date(from:"2026-12-29T10:00:00+09:00")!
var rule = WorkoutReminder()
assert(rule.dates(after:now,calendar:cal,done:false).isEmpty)
rule.enabled = true
rule.days = [3]
let dates = rule.dates(after:now,calendar:cal,done:false)
assert(dates.count == 60 && cal.isDate(dates[0],inSameDayAs:now))
assert(rule.dates(after:now,calendar:cal,done:true).first == dates[1])
assert(rule.dates(after:dates[0],calendar:cal,done:false).first == dates[1])
rule.days = []
assert(rule.dates(after:now,calendar:cal,done:false).isEmpty)
assert(PochiRoomTheme.current(saved:"beach",days:20) == .home)
assert(PochiRoomTheme.current(saved:"beach",days:21) == .beach)
assert(PochiRoomTheme.current(saved:"beach",days:0,unlocked:true) == .beach)
assert(!PochiTesterAccess.opens(environment:"Sandbox",receiptName:nil,enabled:false) && !PochiTesterAccess.opens(environment:nil,receiptName:"sandboxReceipt",enabled:false),"A review build must show the real purchase")
assert(PochiTesterAccess.opens(environment:"Sandbox",receiptName:nil,enabled:true))
assert(!PochiTesterAccess.opens(environment:"Production",receiptName:"sandboxReceipt",enabled:true),"App Store copies stay locked")
assert(!PochiTesterAccess.opens(environment:"Xcode",receiptName:"sandboxReceipt",enabled:true))
assert(PochiTesterAccess.opens(environment:nil,receiptName:"sandboxReceipt",enabled:true))
assert(!PochiTesterAccess.opens(environment:nil,receiptName:"receipt",enabled:true) && !PochiTesterAccess.opens(environment:nil,receiptName:nil,enabled:true))
assert(PochiRoomTheme.current(saved:"unknown",days:100) == .home && PochiRoomTheme.home.isOpen(days:0))
assert([5,6,7,8,17,18,19,20].map(PochiDaylight.at) == [.night,.twilight,.twilight,.day,.day,.twilight,.twilight,.night])
assert(PochiRoomTheme.allCases.map(\.requiredDays) == [0,7,14,21,28,35,42,49],"one place a week")
let weekly = WorkoutReminder.weekly(DateComponents(hour:7,minute:30,weekday:2))
assert(weekly.enabled && weekly.minutes == 450 && weekly.days == [2],"The old weekly reminder keeps its day and time")
func bytes(_ image: CGImage?) -> [UInt8] { Array(image!.dataProvider!.data! as Data) }
// Home on an SE, a Pro Max and an iPad, whose scenes are 160 points tall, then a cropped 240x320 scene.
func home(_ w: Double, _ h: Double) -> PochiScenery.Window {
 PochiScenery.window(view:CGSize(width:w,height:h),scene:CGSize(width:w/h*160,height:160))
}
assert(home(343,180) == .init(top:20,side:0,columns:78) && home(408,190) == .init(top:20,side:0,columns:86) && home(992,190).columns == 210)
assert(PochiScenery.window(view:CGSize(width:320,height:208),scene:CGSize(width:240,height:320)).columns == 60)
let views = [home(343,180), home(361,190), home(408,190), home(712,190), home(992,190),
             PochiScenery.window(view:CGSize(width:320,height:208),scene:CGSize(width:240,height:320))]
for theme in PochiRoomTheme.allCases where theme != .home {
 let scenery = theme.scenery!
 let keys = Set((scenery.map + scenery.tall.art + scenery.small.flatMap(\.art) + scenery.falling).joined()).subtracting(["."])
 assert(keys.allSatisfy { [3,6].contains(scenery.colors[$0]?.count ?? 0) },"\(theme): every key needs its colours")
 assert(scenery.map.count == 80 && scenery.map.allSatisfy { $0.count == 60 })
 var pictures = Set<[UInt8]>()
 for light in PochiDaylight.allCases {
  for second in [false,true] {
   let data = bytes(scenery.image(light,second:second))
   assert(data.count == 60*80*4 && stride(from:3,to:data.count,by:4).allSatisfy { data[$0] == 255 },"\(theme) has a hole")
   pictures.insert(data)
  }
  if theme.canDig { for large in [false,true] {
   assert(bytes(scenery.hole(light,large:large)).contains(255) && bytes(scenery.heap(light,large:large)).contains(255))
  } }
 }
 let moving = scenery.colors.values.contains { $0.count == 6 }
 assert(moving || !scenery.falling.isEmpty,"\(theme) stands still")
 assert(pictures.count == ([.camp,.moon].contains(theme) ? 1 : 3) * (moving ? 2 : 1))
  for window in views {
  let (top, side, columns) = (window.top, window.side, window.columns)
  // The same land with nothing on it shows which pixels belong to the things on it.
  let empty = PochiScenery(map: scenery.map, tall: .init(x: 0, y: 0, joint: 0, cut: 0, step: 1, leans: false, art: ["."]),
      small: [], falling: [], colors: scenery.colors).rows(top: top, side: side, columns: columns)
  for second in [false,true] {
   let rows = scenery.rows(second: second, top: top, side: side, columns: columns, twin: theme.hasTwin)
   assert(rows.count == 80 && rows.allSatisfy { $0.count == columns })
   for y in 0..<80 { for (x, pair) in zip(rows[y], empty[y]).enumerated() where pair.0 != pair.1 {
    assert((top..<80 - top).contains(y) && (side..<columns - side).contains(x), "\(theme) cut off at \(x),\(y) in \(window)")
   } }
  }
 }
}
assert(PochiScenery.window(view: .zero, scene: .zero) == .init())
print("PASS: reminder dates, places and scenery")
