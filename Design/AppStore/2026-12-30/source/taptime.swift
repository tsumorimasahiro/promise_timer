import AVFoundation
// taptime <mov> <x> <y> : second at which the green save button leaves that point
let a=CommandLine.arguments, asset=AVURLAsset(url:URL(fileURLWithPath:a[1])), g=AVAssetImageGenerator(asset:asset); g.requestedTimeToleranceBefore=CMTime(value:1,timescale:10); g.requestedTimeToleranceAfter = .zero
let x=Int(a[2])!, y=Int(a[3])!; var seen=false, t=0.0
while t<asset.duration.seconds-0.1 {
 if let i=try? g.copyCGImage(at:CMTime(seconds:t,preferredTimescale:600),actualTime:nil), let d=i.cropping(to:CGRect(x:x,y:y,width:2,height:2)) {
  var p=[UInt8](repeating:0,count:4); let c=CGContext(data:&p,width:1,height:1,bitsPerComponent:8,bytesPerRow:4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!; c.draw(d,in:CGRect(x:0,y:0,width:1,height:1))
  let green=Int(p[1])>Int(p[0])+30 && p[0]<110
  if green { seen=true } else if seen { print(String(format:"%.2f",t)); exit(0) } }
 t+=0.05 }
print("none"); exit(1)
