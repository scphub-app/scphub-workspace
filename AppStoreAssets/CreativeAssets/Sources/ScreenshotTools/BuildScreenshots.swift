import AppKit
import Foundation

let args=CommandLine.arguments
let root=URL(fileURLWithPath:args.count>1 ? args[1] : "/Users/swift/Desktop/scphub-workspace.nosync/AppStoreAssets/CreativeAssets")
let raw=root.appendingPathComponent("Sources/Captures")
let out=root.appendingPathComponent("Screenshots")
let cyan=NSColor(srgbRed:0.04,green:0.72,blue:0.86,alpha:1)
let copy:[String:[(String,String,String)]]=[
 "zh-Hans":[("所有档案，\n随手翻阅。","从站点到系列，轻松开启探索。","浏览"),("想找的档案，\n一搜即达。","按标题与内容，找到下一篇想读的故事。","搜索"),("让阅读，\n回归内容。","插图、图注与正文，完整呈现档案。","阅读"),("读完故事，\n再看讨论。","在档案中直接查看读者评论。","评论")],
 "ja":[("気になる記録を、\n次々と。","サイトからシリーズへ、広がる探索。","閲覧"),("読みたい記録を、\nすぐ検索。","タイトルや本文から、次の一編へ。","検索"),("読むことに、\n集中しよう。","画像も、見出しも。記録をそのままに。","読書"),("物語の先に、\nみんなの声。","記事からそのままコメントをチェック。","コメント")],
 "en":[("An archive.\nEndless discovery.","Explore sites, series, and stories.","BROWSE"),("Find your\nnext read.","Search titles and content. Discover more.","SEARCH"),("Just you.\nAnd the unknown.","Images, captions, and stories. All in view.","READ"),("The story ends.\nDiscussion begins.","Read the comments, right inside the app.","COMMENTS")]
]
let scenes=["browse","search","read","comments"]
func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ H:CGFloat)->NSRect {NSRect(x:x,y:H-y-h,width:w,height:h)}
func writePNG(_ rep:NSBitmapImageRep,_ dest:URL) throws {
 try rep.representation(using:.png,properties:[:])!.write(to:dest)
}
for platform in ["iPhone","iPad","Mac"] {
 for lang in ["zh-Hans","ja","en"] {
  for i in 0..<4 {
   let source=raw.appendingPathComponent("\(platform)-\(lang)-0\(i+1)-\(scenes[i]).png")
   guard let image=NSImage(contentsOf:source) else {continue}
   let W:CGFloat=platform=="iPhone" ? 1206:platform=="iPad" ? 2752:2880
   let H:CGFloat=platform=="iPhone" ? 2622:platform=="iPad" ? 2064:1800
   let cg=CGContext(data:nil,width:Int(W),height:Int(H),bitsPerComponent:8,bytesPerRow:Int(W)*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
   let ctx=NSGraphicsContext(cgContext:cg,flipped:false)
   NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=ctx
   ctx.imageInterpolation = .high
   let dark=i==1 || i==3
   let bg=NSColor(srgbRed:dark ? 0.045:0.965,green:dark ? 0.05:0.970,blue:dark ? 0.06:0.972,alpha:1)
   let fg=dark ? NSColor.white:NSColor(srgbRed:0.045,green:0.05,blue:0.06,alpha:1)
   let muted=NSColor(srgbRed:dark ? 0.68:0.36,green:dark ? 0.72:0.39,blue:dark ? 0.75:0.42,alpha:1)
   bg.setFill();NSRect(x:0,y:0,width:W,height:H).fill()
   // Fine registration lines and a cyan marker echo a digital archive.
   let left:CGFloat=platform=="iPhone" ? 88:140
   let line=NSBezierPath();line.move(to:NSPoint(x:left,y:H-128));line.line(to:NSPoint(x:W-left,y:H-128));line.lineWidth=1
   fg.withAlphaComponent(0.13).setStroke();line.stroke()
   cyan.setFill();rect(left,125,platform=="iPhone" ? 92:160,5,H).fill()
   func text(_ s:String,_ x:CGFloat,_ top:CGFloat,_ w:CGFloat,_ h:CGFloat,_ size:CGFloat,_ weight:NSFont.Weight,_ color:NSColor,_ tracking:CGFloat=0) {
    let p=NSMutableParagraphStyle();p.lineSpacing=size*0.05;p.lineBreakMode = .byWordWrapping
    let attrs:[NSAttributedString.Key:Any]=[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:color,.paragraphStyle:p,.kern:tracking]
    (s as NSString).draw(in:rect(x,top,w,h,H),withAttributes:attrs)
   }
   text("SCPHub",left,platform=="iPhone" ? 58:50,450,65,platform=="iPhone" ? 43:50,.bold,fg,-1.2)
   let meta=String(format:"0%d / 04",i+1)
   text(meta,W-left-(platform=="iPhone" ? 175:230),platform=="iPhone" ? 71:66,230,42,platform=="iPhone" ? 25:29,.medium,muted,1.8)
   let c=copy[lang]![i]
   if platform=="iPhone" {
    var font:CGFloat=lang=="en" ? 82:84
    if lang=="ja" {font=79}
    text(c.0,left,180,W-2*left,220,font,.bold,fg,-2)
    text(c.1,left,400,W-2*left,78,31,.regular,muted)
   } else {
    let headline=c.0.replacingOccurrences(of:"\n",with:lang=="en" ? " ":"")
    text(headline,left,158,W-2*left,130,platform=="iPad" ? 96:100,.bold,fg,-2)
    text(c.1,left,278,W-2*left,75,43,.regular,muted)
   }
   let frame:NSRect
   if platform=="iPhone" {
    if i>=2 {frame=rect(100,552,1006,1006*image.size.height/image.size.width,H)}
    else {frame=rect(151,514,904,1965.5,H)}
   }
   else if platform=="iPad" {
    if i>=1 {let ratio=image.size.width/image.size.height;let width=min(2380,1500*ratio);frame=rect((W-width)/2,450+(1500-width/ratio)/2,width,width/ratio,H)}
    else {frame=rect(296,386,2160,1620,H)}
   }
   else {
    let ratio=image.size.width/image.size.height
    let width=min(2510,1340*ratio);let height=width/ratio
    frame=rect((W-width)/2,378+(1340-height)/2,width,height,H)
   }
   let edge:CGFloat=platform=="iPhone" ? 14:12
   let radius:CGFloat=platform=="iPhone" ? 63:24
   let outer=NSBezierPath(roundedRect:frame.insetBy(dx:-edge,dy:-edge),xRadius:radius+edge,yRadius:radius+edge)
   let shadow=NSShadow();shadow.shadowColor=NSColor.black.withAlphaComponent(dark ? 0.55:0.17);shadow.shadowBlurRadius=35;shadow.shadowOffset=NSSize(width:0,height:-16)
   NSGraphicsContext.saveGraphicsState();shadow.set();NSColor(srgbRed:0.12,green:0.13,blue:0.14,alpha:1).setFill();outer.fill();NSGraphicsContext.restoreGraphicsState()
   NSGraphicsContext.saveGraphicsState();NSBezierPath(roundedRect:frame,xRadius:radius,yRadius:radius).addClip()
   image.draw(in:frame,from:.zero,operation:.sourceOver,fraction:1)
   NSGraphicsContext.restoreGraphicsState()
   NSColor.white.withAlphaComponent(0.2).setStroke();outer.lineWidth=1;outer.stroke()
   if platform=="iPhone" {
    text(c.2.uppercased(),left,2534,700,46,25,.medium,muted,2)
    cyan.setFill();rect(W-left-88,2545,88,6,H).fill()
   }
   NSGraphicsContext.restoreGraphicsState()
   let folder=out.appendingPathComponent(platform).appendingPathComponent(lang)
   try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
   let dest=folder.appendingPathComponent("0\(i+1)-\(scenes[i])-\(Int(W))x\(Int(H)).png")
   try writePNG(NSBitmapImageRep(cgImage:cg.makeImage()!),dest)
   print(dest.path)
  }
 }
}
