import Foundation
import UIKit
import Vision
import ImageIO
import PDFKit

enum DocumentVision {
    private static func recognize(_ image:CGImage) throws -> String {
        let request=VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection=true
        let supported=(try? request.supportedRecognitionLanguages()) ?? ["en-US"]
        let preferred=["zh-Hans","zh-Hant","en-US"].filter{supported.contains($0)}
        if !preferred.isEmpty {request.recognitionLanguages=preferred}
        try VNImageRequestHandler(cgImage:image,options:[:]).perform([request])
        return (request.results ?? []).compactMap{$0.topCandidates(1).first?.string}.joined(separator:"\n")
    }
    static func photo(_ url:URL) throws -> String {
        guard let source=CGImageSourceCreateWithURL(url as CFURL,nil),
              let image=CGImageSourceCreateThumbnailAtIndex(source,0,[
                kCGImageSourceCreateThumbnailFromImageAlways:true,
                kCGImageSourceCreateThumbnailWithTransform:true,
                kCGImageSourceThumbnailMaxPixelSize:2400
              ] as CFDictionary) else {throw NSError(domain:"ZhiweiOCR",code:1,userInfo:[NSLocalizedDescriptionKey:"无法解码图片"])}
        return try recognize(image)
    }
    static func scannedPage(_ page:PDFPage) throws -> String {
        let bounds=page.bounds(for:.mediaBox)
        guard bounds.width>0,bounds.height>0 else{return ""}
        let scale=min(3,1800/max(bounds.width,bounds.height))
        let size=CGSize(width:max(1,bounds.width*scale),height:max(1,bounds.height*scale))
        let format=UIGraphicsImageRendererFormat()
        format.scale=1;format.opaque=true
        let rendered=UIGraphicsImageRenderer(size:size,format:format).image{renderer in
            UIColor.white.setFill();renderer.fill(CGRect(origin:.zero,size:size))
            renderer.cgContext.translateBy(x:0,y:size.height)
            renderer.cgContext.scaleBy(x:scale,y:-scale)
            renderer.cgContext.translateBy(x:-bounds.minX,y:-bounds.minY)
            page.draw(with:.mediaBox,to:renderer.cgContext)
        }
        guard let image=rendered.cgImage else{return ""}
        return try recognize(image)
    }
}
