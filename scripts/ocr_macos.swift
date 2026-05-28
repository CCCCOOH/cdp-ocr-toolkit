#!/usr/bin/env xcrun swift
/**
 * ocr_macos.swift — OCR an image using macOS Vision framework
 *
 * Supports Chinese (zh-Hans) + English text recognition.
 * No third-party dependencies required — uses Apple's built-in Vision.
 *
 * Usage: swift ocr_macos.swift <image_path>
 *
 * Example:
 *   swift ocr_macos.swift /tmp/screenshot.png
 */

import Vision
import AppKit

guard #available(macOS 10.15, *) else {
    fputs("Error: Requires macOS 10.15+\n", stderr)
    exit(1)
}

let path = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "/tmp/cdp_screenshot.png"

let url = URL(fileURLWithPath: path)
guard let image = NSImage(contentsOf: url) else {
    fputs("Error: Cannot load image at \(path)\n", stderr)
    exit(1)
}
guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fputs("Error: Cannot get CGImage representation\n", stderr)
    exit(1)
}

let request = VNRecognizeTextRequest { request, error in
    if let error = error {
        fputs("Error: \(error)\n", stderr)
        exit(1)
    }
    guard let observations = request.results as? [VNRecognizedTextObservation] else {
        fputs("Error: No OCR results\n", stderr)
        exit(1)
    }
    for obs in observations {
        guard let candidate = obs.topCandidates(1).first else { continue }
        print(candidate.string)
    }
}

request.recognitionLanguages = ["zh-Hans", "en-US"]
request.recognitionLevel = .accurate
request.usesLanguageCorrection = false

let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
do {
    try handler.perform([request])
} catch {
    fputs("Error: \(error)\n", stderr)
    exit(1)
}
