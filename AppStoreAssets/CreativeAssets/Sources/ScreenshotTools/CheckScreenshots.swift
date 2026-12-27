import Foundation
import Vision
let root=URL(fileURLWithPath:"/Users/swift/Desktop/scphub-workspace.nosync/AppStoreAssets/CreativeAssets")
let manager=FileManager.default
var records:[[String:Any]]=[]
let files=(manager.enumerator(at:root.appendingPathComponent("Screenshots"),includingPropertiesForKeys:nil)!.allObjects as! [URL]).filter{$0.pathExtension=="png"}.sorted{$0.path<$1.path}
for f in files {
 let lang=f.deletingLastPathComponent().lastPathComponent
 let req=VNRecognizeTextRequest();req.recognitionLevel = .accurate;req.usesLanguageCorrection=false
 req.recognitionLanguages = lang=="zh-Hans" ? ["zh-Hans","en-US"]:lang=="ja" ? ["ja-JP","en-US"]:["en-US"]
 try VNImageRequestHandler(url:f).perform([req])
 let texts=(req.results ?? []).compactMap{$0.topCandidates(1).first?.string}
 let joined=texts.joined(separator:" ").lowercased()
 let forbidden=["test mode","this is a 320x50 test ad","oiercc","@oiercc","fuck","真他妈"]
 let hits=forbidden.filter{joined.contains($0)}
 let top=(req.results ?? []).filter{$0.boundingBox.midY>0.81}.compactMap{$0.topCandidates(1).first?.string}
 var row:[String:Any]=["file":String(f.path.dropFirst(root.path.count+1)),"marketing_text_ocr":top,"forbidden_text_hits":hits,"recognized_line_count":texts.count]
 if f.lastPathComponent.contains("03-read") {row["reading_text_ocr"]=texts;row["rich_article_number_present"]=joined.contains("131")}
 records.append(row)
}
let json=try JSONSerialization.data(withJSONObject:records,options:[.prettyPrinted,.sortedKeys,.withoutEscapingSlashes]);try json.write(to:root.appendingPathComponent("Review/screenshots-ocr-check.json"))
print("Checked \(records.count) screenshots; forbidden-text hits: \(records.filter{!($0["forbidden_text_hits"] as! [String]).isEmpty}.count)")
