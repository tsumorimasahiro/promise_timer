import AppKit
// ready <png> x y w h : number of distinct coarse colours inside the region
let a=CommandLine.arguments, i=CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath:a[1]) as CFURL,nil)!,0,nil)!
let r=CGRect(x:Int(a[2])!,y:Int(a[3])!,width:Int(a[4])!,height:Int(a[5])!), W=160,H=80
let c=CGContext(data:nil,width:W,height:H,bitsPerComponent:8,bytesPerRow:W*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
c.interpolationQuality = .none; c.draw(i.cropping(to:r)!,in:CGRect(x:0,y:0,width:W,height:H))
let p=c.data!.assumingMemoryBound(to:UInt8.self); var n:[Int:Int]=[:]
for k in 0..<W*H { n[Int(p[k*4]>>5)<<6|Int(p[k*4+1]>>5)<<3|Int(p[k*4+2]>>5),default:0]+=1 }
print(n.values.filter{ $0>=12 }.count)
