import AppKit
// Store composition. Screens are real captures; headline, background and phone frame are drawn.
// Usage: render_stills <shots dir> <output dir>
let shots=CommandLine.arguments[1], out=CommandLine.arguments[2], W=1320, H=2868
let space=CGColorSpace(name:CGColorSpace.sRGB)!
func rgb(_ v:Int)->CGColor { CGColor(srgbRed:CGFloat(v>>16&255)/255,green:CGFloat(v>>8&255)/255,blue:CGFloat(v&255)/255,alpha:1) }
func read(_ n:String)->CGImage { CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath:"\(shots)/\(n).png") as CFURL,nil)!,0,nil)! }
func write(_ i:CGImage,_ n:String){ let d=CGImageDestinationCreateWithURL(URL(fileURLWithPath:"\(out)/\(n).png") as CFURL,"public.png" as CFString,1,nil)!; CGImageDestinationAddImage(d,i,nil); precondition(CGImageDestinationFinalize(d)) }
let c=CGContext(data:nil,width:W,height:H,bitsPerComponent:8,bytesPerRow:W*4,space:space,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
func box(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat)->CGRect { CGRect(x:x,y:CGFloat(H)-y-h,width:w,height:h) }
func fill(_ r:CGRect,_ rad:CGFloat,_ v:Int){ c.setFillColor(rgb(v)); c.addPath(CGPath(roundedRect:r,cornerWidth:rad,cornerHeight:rad,transform:nil)); c.fillPath() }
func put(_ i:CGImage,_ r:CGRect,_ rad:CGFloat){ c.saveGState(); c.addPath(CGPath(roundedRect:r,cornerWidth:rad,cornerHeight:rad,transform:nil)); c.clip(); c.interpolationQuality = .high; c.draw(i,in:r); c.restoreGState() }
func text(_ s:String,_ size:CGFloat,_ y:CGFloat,_ v:Int,left:CGFloat?=nil,weight:String="W8"){
 let l=CTLineCreateWithAttributedString(NSAttributedString(string:s,attributes:[.font:NSFont(name:"HiraginoSans-\(weight)",size:size)!,.foregroundColor:NSColor(cgColor:rgb(v))!]))
 let w=CGFloat(CTLineGetTypographicBounds(l,nil,nil,nil)), hang:CGFloat=s.hasSuffix("、")||s.hasSuffix("。") ? size*0.25:0
 precondition(w<=1290,"too wide: \(s) \(w)"); c.textPosition=CGPoint(x:left ?? (CGFloat(W)-w)/2+hang,y:CGFloat(H)-y-size*0.88); CTLineDraw(l,c) }
let room=CGRect(x:48,y:343,width:1224,height:568)
struct Slide { let name,a,b:String; let sky,land:Int; var dark=false; let kind:Kind }
enum Kind { case pop(String), phone(String), grid([(String,CGFloat)]), rows([(String,String)]) }
let slides=[
 Slide(name:"01-together",a:"犬と一緒に、",b:"おうち筋トレ。",sky:0xD8E8EA,land:0xB5C98F,kind:.pop("push")),
 Slide(name:"02-rooms",a:"7日ごとに、",b:"新しい部屋。",sky:0xFFF7F0,land:0xFFF7F0,kind:.grid([("sakura",440),("beach",440),("summer",440),("autumn",440),("snow",440),("camp",440),("moon",0)])),
 Slide(name:"03-exercises",a:"どの種目も、",b:"ぽちと一緒。",sky:0xF3E3CB,land:0xF3E3CB,kind:.rows([("crunch","腹筋"),("bridge","ヒップリフト"),("lunge","ランジ")])),
 Slide(name:"04-plank",a:"プランクは、",b:"足あとタイマー。",sky:0x46527B,land:0x687F70,dark:true,kind:.pop("plank")),
 Slide(name:"05-five",a:"まずは、",b:"スクワット5回。",sky:0xE3DCC6,land:0xB2C4A3,kind:.pop("squat")),
 Slide(name:"06-calendar",a:"続けた日が、",b:"ひと目でわかる。",sky:0xE4F0E2,land:0xE4F0E2,kind:.phone("cal"))]
var made:[CGImage]=[]
for s in slides {
 fill(box(0,0,CGFloat(W),CGFloat(H)),0,s.sky); if s.land != s.sky { fill(box(0,1500,CGFloat(W),CGFloat(H)),0,s.land) }
 text(s.a,150,150,s.dark ? 0xFFF7F0:0x4A3226); text(s.b,150,350,s.dark ? 0xFFD675:0x236B45)
 func phone(_ im:CGImage,_ y:CGFloat){ let w:CGFloat=1170,h=w*CGFloat(H)/CGFloat(W),x=(CGFloat(W)-w)/2; fill(box(x-24,y-24,w+48,h+48),170,0x17171A); put(im,box(x,y,w,h),146); fill(box(x+w/2-180,y+34,360,112),56,0) }
 switch s.kind {
 case .phone(let n): phone(read(n),680)
 case .pop(let n):
  let im=read(n), y:CGFloat=680, k:CGFloat=1170/1320; phone(im,y)
  let w:CGFloat=1264, h=w*room.height/room.width, mid=y+room.midY*k
  let r=box((CGFloat(W)-w)/2,mid-h/2,w,h); fill(r.insetBy(dx:-12,dy:-12),52,0x4A3226); put(im.cropping(to:room.insetBy(dx:4,dy:4))!,r,42)
 case .grid(let list):
  for (i,g) in list.enumerated(){ let full=i==6, src=full ? room.insetBy(dx:4,dy:4):CGRect(x:g.1,y:room.minY+4,width:room.maxX-g.1-4,height:room.height-8), w:CGFloat=full ? 1210:590, h=w*src.height/src.width, small:CGFloat=590*560/828
   put(read("room-"+g.0).cropping(to:src)!,box(i%2==0 ? 55:675,680+CGFloat(i/2)*(small+30),w,h),44) }
 case .rows(let list):
  for (i,g) in list.enumerated(){ let w:CGFloat=1210,h=w*room.height/room.width; let y=690+CGFloat(i)*(h+140); text(g.1,76,y,0x4A3226,left:70); put(read(g.0).cropping(to:room.insetBy(dx:4,dy:4))!,box(55,y+104,w,h),42) }
 }
 if s.name.hasPrefix("01") { let d=CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath:CommandLine.arguments[3]) as CFURL,nil)!,0,nil)!, w:CGFloat=780, h=w*CGFloat(d.height)/CGFloat(d.width); c.interpolationQuality = .none; c.draw(d,in:box(-40,CGFloat(H)-h+20,w,h)) }
 let i=c.makeImage()!; made.append(i); write(i,s.name)
}
for (n,w) in [("overview",440),("search-size",120)] { let h=w*H/W,g=24,x=CGContext(data:nil,width:(w+g)*made.count+g,height:h+2*g,bitsPerComponent:8,bytesPerRow:0,space:space,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!; x.setFillColor(rgb(0x8A8F92)); x.fill(CGRect(x:0,y:0,width:x.width,height:x.height)); x.interpolationQuality = .high
 for(i,m)in made.enumerated(){ x.draw(m,in:CGRect(x:g+i*(w+g),y:g,width:w,height:h)) }; write(x.makeImage()!,n) }
