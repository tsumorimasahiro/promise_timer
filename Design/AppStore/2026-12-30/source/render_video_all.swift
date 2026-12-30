import AVFoundation
import AppKit
// Usage: render_video <shots dir> <out.mp4> <tap second in v-record.mov> <lang> <phone|pad> <titles.json>
struct Clip { let f:String; let from:Double; let len:Double; let speed:Double; let title:Int; var tap=0.0 }
struct Job { let name:String; let w,h:Int; let pad:Bool; let titles:[[String]]; let clips:[Clip] }
let dir=CommandLine.arguments[1], tapAt=Double(CommandLine.arguments[3])!
let lang=CommandLine.arguments[4], isPad=CommandLine.arguments[5]=="pad"
let TT=(try! JSONSerialization.jsonObject(with:Data(contentsOf:URL(fileURLWithPath:CommandLine.arguments[6])))) as! [String:[[String]]], tt=TT[lang]!
let jobs=[Job(name:lang+(isPad ? "-ipad":"-iphone"),w:isPad ? 1200:886,h:isPad ? 1600:1920,pad:isPad,titles:[tt[0],tt[2],tt[3],tt[6],tt[1]],
 clips:[Clip(f:"v-push",from:2,len:4.4,speed:1.5,title:0),Clip(f:"v-squat",from:3,len:2.6,speed:1.5,title:1),Clip(f:"v-lunge",from:3,len:2.6,speed:1.5,title:1),
 Clip(f:"v-plank",from:2,len:4.2,speed:3,title:2),Clip(f:"v-record",from:tapAt-1.6,len:3.8,speed:1,title:3,tap:tapAt),
 Clip(f:"v-room-snow",from:2.2,len:2.0,speed:1.5,title:4),Clip(f:"v-room-summer",from:2.2,len:2.0,speed:1.5,title:4),Clip(f:"v-room-moon",from:2.2,len:2.8,speed:1.5,title:4)])]
let job=jobs[0], W=job.w,H=job.h,fps=30,fade=8
let cs=CGColorSpace(name:CGColorSpace.sRGB)!, brown=NSColor(srgbRed:0.29,green:0.196,blue:0.149,alpha:1), font=NSFont(name:["ja":"HiraginoSans-W8","en":"HiraginoSans-W8","ko":"AppleSDGothicNeo-Heavy","zh-Hans":"PingFangSC-Semibold","zh-Hant":"PingFangTC-Semibold"][lang]!,size:job.pad ? 100:lang=="en" ? 86:98)!
var gens:[String:AVAssetImageGenerator]=[:]
func gen(_ f:String)->AVAssetImageGenerator { if let g=gens[f] {return g}; let g=AVAssetImageGenerator(asset:AVURLAsset(url:URL(fileURLWithPath:dir+"/"+f+".mov"))); g.requestedTimeToleranceBefore=CMTime(value:1,timescale:4); g.requestedTimeToleranceAfter = .zero; gens[f]=g; return g }
var last:CGImage?
func frame(_ c:Clip,_ i:Int)->CGImage {
 let t=c.from+Double(i)/Double(fps)*c.speed
 guard let im=try? gen(c.f).copyCGImage(at:CMTime(seconds:t,preferredTimescale:600),actualTime:nil) else { fatalError("missing \(c.f) \(t)") }
 let x=CGContext(data:nil,width:W,height:H,bitsPerComponent:8,bytesPerRow:0,space:cs,bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue|CGBitmapInfo.byteOrder32Little.rawValue)!
 x.setFillColor(CGColor(srgbRed:1,green:0.969,blue:0.941,alpha:1)); x.fill(CGRect(x:0,y:0,width:W,height:H)); x.interpolationQuality = .high
 let cut=job.pad ? 215:210, head=CGFloat(job.pad ? 360:400), s=CGFloat(W)/CGFloat(im.width)
 let part=im.cropping(to:CGRect(x:0,y:cut,width:im.width,height:im.height-cut))!
 x.draw(part,in:CGRect(x:0,y:CGFloat(H)-head-CGFloat(part.height)*s,width:CGFloat(W),height:CGFloat(part.height)*s))
 if c.tap>0 { let q=(t-(c.tap-0.6))/0.75; if q>0,q<1 { let amount=CGFloat(sin(q * .pi)), rad:CGFloat=58, cx=CGFloat(W)/2, cy=CGFloat(H)-head-((job.pad ? 926:1326)-CGFloat(cut))*s
   x.setFillColor(CGColor(srgbRed:1,green:1,blue:1,alpha:0.55*amount)); x.fillEllipse(in:CGRect(x:cx-rad,y:cy-rad,width:rad*2,height:rad*2)) } }
 NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current=NSGraphicsContext(cgContext:x,flipped:false)
 let lines=job.titles[c.title]
 for (k,l) in lines.enumerated() { let a=NSAttributedString(string:l,attributes:[.font:font,.foregroundColor:k==0 ? brown:NSColor(srgbRed:0.137,green:0.42,blue:0.27,alpha:1)]); precondition(a.size().width<CGFloat(W)-40,"title too wide"); a.draw(at:NSPoint(x:(CGFloat(W)-a.size().width)/2,y:CGFloat(H)-(job.pad ? 185:215)-CGFloat(k)*132)) }
 NSGraphicsContext.restoreGraphicsState(); return x.makeImage()! }
let out=URL(fileURLWithPath:CommandLine.arguments[2]); try? FileManager.default.removeItem(at:out)
let w=try! AVAssetWriter(outputURL:out,fileType:.mp4)
let v=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:W,AVVideoHeightKey:H,AVVideoColorPropertiesKey:[AVVideoColorPrimariesKey:AVVideoColorPrimaries_ITU_R_709_2,AVVideoTransferFunctionKey:AVVideoTransferFunction_ITU_R_709_2,AVVideoYCbCrMatrixKey:AVVideoYCbCrMatrix_ITU_R_709_2],AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:11_000_000,AVVideoProfileLevelKey:AVVideoProfileLevelH264High40,AVVideoExpectedSourceFrameRateKey:30]])
let ad=AVAssetWriterInputPixelBufferAdaptor(assetWriterInput:v,sourcePixelBufferAttributes:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_32BGRA,kCVPixelBufferWidthKey as String:W,kCVPixelBufferHeightKey as String:H])
// A silent stereo track: App Store Connect can refuse a preview that has none.
let au=AVAssetWriterInput(mediaType:.audio,outputSettings:[AVFormatIDKey:kAudioFormatMPEG4AAC,AVNumberOfChannelsKey:2,AVSampleRateKey:44100,AVEncoderBitRateKey:256000])
w.add(v); w.add(au); w.startWriting(); w.startSession(atSourceTime:.zero)
let lens=job.clips.map{ Int(($0.len*Double(fps)).rounded()) }, total=lens.reduce(0,+)-fade*(lens.count-1)
var asbd=AudioStreamBasicDescription(mSampleRate:44100,mFormatID:kAudioFormatLinearPCM,mFormatFlags:kAudioFormatFlagIsSignedInteger|kAudioFormatFlagIsPacked,mBytesPerPacket:4,mFramesPerPacket:1,mBytesPerFrame:4,mChannelsPerFrame:2,mBitsPerChannel:16,mReserved:0), fd:CMAudioFormatDescription?
CMAudioFormatDescriptionCreate(allocator:nil,asbd:&asbd,layoutSize:0,layout:nil,magicCookieSize:0,magicCookie:nil,extensions:nil,formatDescriptionOut:&fd)
func sound(_ n:Int) { var b:CMBlockBuffer?; let c=1470*4; CMBlockBufferCreateWithMemoryBlock(allocator:nil,memoryBlock:nil,blockLength:c,blockAllocator:nil,customBlockSource:nil,offsetToData:0,dataLength:c,flags:kCMBlockBufferAssureMemoryNowFlag,blockBufferOut:&b); CMBlockBufferFillDataBytes(with:0,blockBuffer:b!,offsetIntoDestination:0,dataLength:c)
 var sb:CMSampleBuffer?; CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator:nil,dataBuffer:b!,formatDescription:fd!,sampleCount:1470,presentationTimeStamp:CMTime(value:Int64(n*1470),timescale:44100),packetDescriptions:nil,sampleBufferOut:&sb); precondition(au.append(sb!)) }
var beat=0; let quiet=DispatchSemaphore(value:0)
au.requestMediaDataWhenReady(on:DispatchQueue(label:"sound")) { while au.isReadyForMoreMediaData { if beat==total { au.markAsFinished(); quiet.signal(); return }; sound(beat); beat+=1 } }
var starts=[0]; for l in lens.dropLast() { starts.append(starts.last!+l-fade) }
for n in 0..<total { autoreleasepool {
 var img:CGImage?
 for (k,c) in job.clips.enumerated() where n>=starts[k] && n<starts[k]+lens[k] {
  let f=frame(c,n-starts[k]); guard let under=img else { img=f; continue }
  let x=CGContext(data:nil,width:W,height:H,bitsPerComponent:8,bytesPerRow:0,space:cs,bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue|CGBitmapInfo.byteOrder32Little.rawValue)!; let b=CGRect(x:0,y:0,width:W,height:H); x.draw(under,in:b); x.setAlpha(CGFloat(n-starts[k]+1)/CGFloat(fade+1)); x.draw(f,in:b); img=x.makeImage() }
 while !v.isReadyForMoreMediaData { usleep(1000) }
 var pb:CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil,ad.pixelBufferPool!,&pb); CVPixelBufferLockBaseAddress(pb!,[])
 CGContext(data:CVPixelBufferGetBaseAddress(pb!),width:W,height:H,bitsPerComponent:8,bytesPerRow:CVPixelBufferGetBytesPerRow(pb!),space:cs,bitmapInfo:CGImageAlphaInfo.premultipliedFirst.rawValue|CGBitmapInfo.byteOrder32Little.rawValue)!.draw(img!,in:CGRect(x:0,y:0,width:W,height:H)); CVPixelBufferUnlockBaseAddress(pb!,[])
 precondition(ad.append(pb!,withPresentationTime:CMTime(value:Int64(n),timescale:30))) } }
v.markAsFinished(); quiet.wait(); let sem=DispatchSemaphore(value:0); w.finishWriting { sem.signal() }; sem.wait(); precondition(w.status == .completed)
let a=AVURLAsset(url:out); for t in a.tracks { print(job.name,t.mediaType.rawValue,t.naturalSize,t.nominalFrameRate,Int(t.estimatedDataRate),String(format:"%.2f",a.duration.seconds)) }
