//
//  TextRecognizer.swift
//  HardCopy
//
//  Created by rsingh on 3/26/25.
//

import Vision

class TextRecognizer {
    /// Calls back on a background queue, with no lines if recognition fails.
    func recognizeLines(in image: CGImage, completion: @escaping ([RecognizedLine]) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let request = VNRecognizeTextRequest()
            request.recognitionLanguages = ["en-US"]
            request.recognitionLevel = .accurate

            do {
                try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
            } catch {
                print("Failed to perform text recognition: \(error)")
            }

            completion((request.results ?? []).compactMap { observation in
                observation.topCandidates(1).first.map {
                    RecognizedLine(text: $0.string, box: observation.boundingBox)
                }
            })
        }
    }
}
