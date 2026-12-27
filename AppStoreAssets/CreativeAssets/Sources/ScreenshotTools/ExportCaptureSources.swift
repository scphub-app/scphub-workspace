import Foundation
import CoreGraphics
import ImageIO
import CryptoKit
let from=URL(fileURLWithPath:"/tmp/scphub-selected-native")
let to=URL(fileURLWithPath:"/Users/swift/Desktop/scphub-workspace.nosync/AppStoreAssets/CreativeAssets/Sources/Captures")
try FileManager.default.createDirectory(at:to,withIntermediateDirectories:true)
var report:[[String:Any]]=[]
for file in try FileManager.default.contentsOfDirectory(at:from,includingPropertiesForKeys:nil).sorted(by:{$0.lastPathComponent<$1.lastPathComponent}) {
 guard let src=CGImageSourceCreateWithURL(file as CFURL,nil),let cg=CGImageSourceCreateThumbnailAtIndex(src,0,[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:10000] as CFDictionary) else {continue}
 let name=file.deletingPathExtension().lastPathComponent
 let detail=name.contains("-03-read") || name.contains("-04-comments") || (!name.hasPrefix("iPhone-") && name.contains("-02-search"))
 let standaloneSheet=name.hasPrefix("Mac-") && name.contains("-04-comments") && cg.width<2200
 let macRead=name.hasPrefix("Mac-") && name.contains("-03-read")
 let crop=CGRect(x:macRead ? 40:0,y:macRead ? 104:0,width:macRead ? cg.width-80:cg.width,height:(detail && !standaloneSheet ? Int(Double(cg.height)*0.79):cg.height)-(macRead ? 104:0))
 let area=cg.cropping(to:crop)!
 let ctx=CGContext(data:nil,width:area.width,height:area.height,bitsPerComponent:8,bytesPerRow:area.width*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
 ctx.setFillColor(CGColor(gray:1,alpha:1));ctx.fill(CGRect(x:0,y:0,width:area.width,height:area.height));ctx.draw(area,in:CGRect(x:0,y:0,width:area.width,height:area.height))
 let dest=to.appendingPathComponent(name+".png")
 let writer=CGImageDestinationCreateWithURL(dest as CFURL,"public.png" as CFString,1,nil)!
 CGImageDestinationAddImage(writer,ctx.makeImage()!,nil);assert(CGImageDestinationFinalize(writer))
 report.append(["file":dest.lastPathComponent,"native_file":file.path,"native_sha256":SHA256.hash(data:try Data(contentsOf:file)).map{String(format:"%02x",$0)}.joined(),"exported_sha256":SHA256.hash(data:try Data(contentsOf:dest)).map{String(format:"%02x",$0)}.joined(),"native_size":[cg.width,cg.height],"crop_top_left_pixels":[Int(crop.minX),Int(crop.minY),Int(crop.width),Int(crop.height)],"purpose":detail ? "Native UI detail framing":"Complete native UI capture"])
}
try JSONSerialization.data(withJSONObject:report,options:[.prettyPrinted,.sortedKeys,.withoutEscapingSlashes]).write(to:to.appendingPathComponent("capture-framing.json"))
print("Exported \(report.count) native capture sources")
