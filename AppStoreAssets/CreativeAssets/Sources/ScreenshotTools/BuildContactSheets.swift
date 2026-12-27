import AppKit
import Foundation
let root=URL(fileURLWithPath:"/Users/swift/Desktop/scphub-workspace.nosync/AppStoreAssets/CreativeAssets")
let languages=[("zh-Hans","简体中文"),("ja","日本語"),("en","English")]
for (lang,label) in languages {
 let W:CGFloat=2080,H:CGFloat=2250
 let cg=CGContext(data:nil,width:Int(W),height:Int(H),bitsPerComponent:8,bytesPerRow:Int(W)*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
 NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=NSGraphicsContext(cgContext:cg,flipped:false)
 NSColor(srgbRed:0.91,green:0.92,blue:0.93,alpha:1).setFill();NSRect(x:0,y:0,width:W,height:H).fill()
 func text(_ s:String,_ x:CGFloat,_ y:CGFloat,_ size:CGFloat){(s as NSString).draw(at:NSPoint(x:x,y:H-y-size-3),withAttributes:[.font:NSFont.systemFont(ofSize:size,weight:.semibold),.foregroundColor:NSColor.black])}
 text("SCPHub  /  App Store Screenshots",46,24,40);text(label,1700,30,32)
 for (p,top,w,h) in [("iPhone",CGFloat(125),CGFloat(480),CGFloat(1043.6)),("iPad",CGFloat(1272),CGFloat(480),CGFloat(360)),("Mac",CGFloat(1740),CGFloat(480),CGFloat(300))] {
  text(p,46,top-52,30)
  let folder=root.appendingPathComponent("Screenshots/\(p)/\(lang)")
  let files=(try? FileManager.default.contentsOfDirectory(at:folder,includingPropertiesForKeys:nil).filter{$0.pathExtension=="png"}.sorted{$0.lastPathComponent<$1.lastPathComponent}) ?? []
  for (i,file) in files.enumerated(){
   guard let img=NSImage(contentsOf:file) else {continue}
   let rect=NSRect(x:46+CGFloat(i)*502,y:H-top-h,width:w,height:h)
   NSGraphicsContext.current?.imageInterpolation = .high;img.draw(in:rect)
  }
 }
 text("浏览 / 検索 / Reading / Comments   ·   Native app captures   ·   2026-10-26",46,2140,24)
 NSGraphicsContext.restoreGraphicsState()
 let dest=root.appendingPathComponent("Review/Screenshots-\(lang)-overview.png")
 try NSBitmapImageRep(cgImage:cg.makeImage()!).representation(using:.png,properties:[:])!.write(to:dest)
 print(dest.path)
}
