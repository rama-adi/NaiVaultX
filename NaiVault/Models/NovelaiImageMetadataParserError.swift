//
//  NovelaiImageMetadataParserError.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//


import Foundation

public enum NovelaiImageMetadataParserError: Error, Equatable {
    case invalidPNG
    case unsupportedImageShape
    case stealthMagicMismatch
    case truncatedStealthPayload
    case gzipDecompressionFailed
    case jsonDecodingFailed
    case signatureMissing
    case signatureInvalid
    case publicKeyInvalid
    case commentJSONInvalid
    case invalidBCHParameters
}
