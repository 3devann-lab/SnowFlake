//
//  PosterExport.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-28.
//

import SwiftUI
import UIKit

@MainActor
enum PosterExport {
    static func image(for doc: PosterDocument, width: CGFloat = 1170) -> UIImage? {
        let height = width * 19.5 / 9.0
        let view = PosterRenderView(doc: doc)
            .frame(width: width, height: height)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        renderer.isOpaque = true
        return renderer.uiImage
    }

    static func save(_ doc: PosterDocument, completion: @escaping (Bool) -> Void) {
        guard let img = image(for: doc) else { completion(false); return }
        PhotoSaver.shared.save(img, completion: completion)
    }
}

final class PhotoSaver: NSObject {
    static let shared = PhotoSaver()
    private var completion: ((Bool) -> Void)?

    func save(_ image: UIImage, completion: @escaping (Bool) -> Void) {
        self.completion = completion
        UIImageWriteToSavedPhotosAlbum(
            image, self,
            #selector(done(_:error:contextInfo:)), nil)
    }

    @objc private func done(_ image: UIImage,
                            error: Error?,
                            contextInfo: UnsafeRawPointer) {
        let ok = error == nil
        DispatchQueue.main.async {
            self.completion?(ok)
            self.completion = nil
        }
    }
}
