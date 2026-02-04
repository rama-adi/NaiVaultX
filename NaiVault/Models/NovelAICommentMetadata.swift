//
//  NovelAICommentMetadata.swift
//  NaiVault
//
//  Created by Rama Adi Nugraha on 04/02/26.
//


import Foundation

/// Typed representation of the NovelAI Comment JSON metadata.
///
/// This structure captures all generation parameters stored in the `Comment` field
/// of NovelAI-generated images, including V4 prompt structures, reference images,
/// and advanced sampling settings.
public struct NovelAICommentMetadata: Codable, Sendable, Equatable {
    // MARK: - Basic Generation Parameters

    /// The main prompt text used for generation.
    public var prompt: String?

    /// Number of sampling steps.
    public var steps: Int?

    /// Image height in pixels.
    public var height: Int?

    /// Image width in pixels.
    public var width: Int?

    /// CFG (Classifier-Free Guidance) scale.
    public var scale: Double?

    /// Unconditional scale value.
    public var uncondScale: Double?

    /// CFG rescale value for dynamic thresholding.
    public var cfgRescale: Double?

    /// Generation seed for reproducibility.
    public var seed: UInt64?

    /// Number of samples to generate.
    public var nSamples: Int?

    /// Noise schedule type (e.g., "karras", "native", "exponential").
    public var noiseSchedule: String?

    /// Whether legacy V3 extend mode is enabled.
    public var legacyV3Extend: Bool?

    // MARK: - Reference Images

    /// Base64-encoded reference images (for Vibe Transfer).
    public var referenceImageMultiple: [String]?

    /// Extracted information from reference images.
    public var referenceInformationExtractedMultiple: [Double]?

    /// Strength values for each reference image.
    public var referenceStrengthMultiple: [Double]?

    // MARK: - Director References

    /// Director reference configuration objects.
    public var directorReferences: [DirectorReference]?

    /// Strength values for director references.
    public var directorReferenceStrengths: [Double]?

    /// Base64-encoded director reference images.
    public var directorReferenceImages: [String]?

    /// Text descriptions for director references.
    public var directorReferenceDescriptions: [String]?

    /// Extracted information from director references.
    public var directorReferenceInformationExtracted: [Double]?

    /// Secondary strength values for director references.
    public var directorReferenceSecondaryStrengths: [Double]?

    // MARK: - V4 Prompts

    /// V4 positive prompt structure with character captions and coordinates.
    public var v4Prompt: V4Prompt?

    /// V4 negative prompt structure.
    public var v4NegativePrompt: V4Prompt?

    // MARK: - Sampler Configuration

    /// Sampler type (e.g., "k_euler_ancestral", "k_euler", "k_dpmpp_2m").
    public var sampler: String?

    /// Whether dynamic thresholding is enabled.
    public var dynamicThresholding: Bool?

    /// Percentile for dynamic thresholding.
    public var dynamicThresholdingPercentile: Double?

    /// Mimic scale for dynamic thresholding.
    public var dynamicThresholdingMimicScale: Double?

    /// Whether SMEA (Self-Matching Euler Ancestral) is enabled.
    public var sm: Bool?

    /// Whether SMEA DYN variant is enabled.
    public var smDyn: Bool?

    /// Skip CFG above this sigma value.
    public var skipCfgAboveSigma: Double?

    /// Skip CFG below this sigma value.
    public var skipCfgBelowSigma: Double?

    // MARK: - ControlNet

    /// ControlNet strength multiplier.
    public var controlnetStrength: Double?

    /// ControlNet model identifier.
    public var controlnetModel: String?

    // MARK: - LoRA

    /// LoRA weights for the UNet.
    public var loraUnetWeights: [String: Double]?

    /// LoRA weights for the CLIP encoder.
    public var loraClipWeights: [String: Double]?

    // MARK: - Advanced Settings

    /// Enables deliberate Euler ancestral bug for compatibility.
    public var deliberateEulerAncestralBug: Bool?

    /// Prefer Brownian tree noise generation.
    public var preferBrownian: Bool?

    /// CFG schedule eligibility mode.
    public var cfgSchedEligibility: String?

    /// Fine detail enhancement mode.
    public var explikeFineDetail: Bool?

    /// Minimize sigma infinity behavior.
    public var minimizeSigmaInf: Bool?

    /// Apply unconditional per-vibe.
    public var uncondPerVibe: Bool?

    /// Use wonky vibe correlation.
    public var wonkyVibeCorrelation: Bool?

    // MARK: - Streaming & Version

    /// Stream format (e.g., "msgpack").
    public var stream: String?

    /// Metadata version.
    public var version: Int?

    /// Negative prompt / unconditional prompt text.
    public var uc: String?

    /// Request type identifier.
    public var requestType: String?

    /// Ed25519 signature hash (Base64).
    public var signedHash: String?

    // MARK: - Extra Passthrough Testing

    /// Additional experimental/debug parameters.
    public var extraPassthroughTesting: ExtraPassthroughTesting?

    // MARK: - Coding Keys

    enum CodingKeys: String, CodingKey {
        case prompt
        case steps
        case height
        case width
        case scale
        case uncondScale = "uncond_scale"
        case cfgRescale = "cfg_rescale"
        case seed
        case nSamples = "n_samples"
        case noiseSchedule = "noise_schedule"
        case legacyV3Extend = "legacy_v3_extend"
        case referenceImageMultiple = "reference_image_multiple"
        case referenceInformationExtractedMultiple = "reference_information_extracted_multiple"
        case referenceStrengthMultiple = "reference_strength_multiple"
        case directorReferences = "director_references"
        case directorReferenceStrengths = "director_reference_strengths"
        case directorReferenceImages = "director_reference_images"
        case directorReferenceDescriptions = "director_reference_descriptions"
        case directorReferenceInformationExtracted = "director_reference_information_extracted"
        case directorReferenceSecondaryStrengths = "director_reference_secondary_strengths"
        case v4Prompt = "v4_prompt"
        case v4NegativePrompt = "v4_negative_prompt"
        case sampler
        case dynamicThresholding = "dynamic_thresholding"
        case dynamicThresholdingPercentile = "dynamic_thresholding_percentile"
        case dynamicThresholdingMimicScale = "dynamic_thresholding_mimic_scale"
        case sm
        case smDyn = "sm_dyn"
        case skipCfgAboveSigma = "skip_cfg_above_sigma"
        case skipCfgBelowSigma = "skip_cfg_below_sigma"
        case controlnetStrength = "controlnet_strength"
        case controlnetModel = "controlnet_model"
        case loraUnetWeights = "lora_unet_weights"
        case loraClipWeights = "lora_clip_weights"
        case deliberateEulerAncestralBug = "deliberate_euler_ancestral_bug"
        case preferBrownian = "prefer_brownian"
        case cfgSchedEligibility = "cfg_sched_eligibility"
        case explikeFineDetail = "explike_fine_detail"
        case minimizeSigmaInf = "minimize_sigma_inf"
        case uncondPerVibe = "uncond_per_vibe"
        case wonkyVibeCorrelation = "wonky_vibe_correlation"
        case stream
        case version
        case uc
        case requestType = "request_type"
        case signedHash = "signed_hash"
        case extraPassthroughTesting = "extra_passthrough_testing"
    }
}

// MARK: - V4 Prompt Structure

/// V4 prompt structure with character captions and coordinates.
public struct V4Prompt: Codable, Sendable, Equatable {
    /// The caption configuration.
    public var caption: V4Caption?

    /// Whether to use coordinate information.
    public var useCoords: Bool?

    /// Whether to use ordering information.
    public var useOrder: Bool?

    /// Whether to use legacy unconditional mode.
    public var legacyUc: Bool?

    enum CodingKeys: String, CodingKey {
        case caption
        case useCoords = "use_coords"
        case useOrder = "use_order"
        case legacyUc = "legacy_uc"
    }
}

/// V4 caption configuration containing base and character-specific prompts.
public struct V4Caption: Codable, Sendable, Equatable {
    /// The base caption text (scene/background).
    public var baseCaption: String?

    /// Character-specific captions with positioning.
    public var charCaptions: [CharacterCaption]?

    enum CodingKeys: String, CodingKey {
        case baseCaption = "base_caption"
        case charCaptions = "char_captions"
    }
}

/// Character-specific caption with center coordinates.
public struct CharacterCaption: Codable, Sendable, Equatable {
    /// The character's caption/prompt text.
    public var charCaption: String?

    /// Center coordinate(s) for the character placement.
    public var centers: [CharacterCenter]?

    enum CodingKeys: String, CodingKey {
        case charCaption = "char_caption"
        case centers
    }
}

/// 2D coordinate for character placement.
public struct CharacterCenter: Codable, Sendable, Equatable {
    /// X coordinate (0.0 to 1.0, left to right).
    public var x: Double?

    /// Y coordinate (0.0 to 1.0, top to bottom).
    public var y: Double?
}

// MARK: - Director Reference

/// Director reference configuration for style/composition guidance.
public struct DirectorReference: Codable, Sendable, Equatable {
    /// Base64-encoded reference image.
    public var image: String?

    /// Description of the reference.
    public var description: String?

    /// Strength of the reference influence.
    public var strength: Double?

    /// Secondary strength value.
    public var secondaryStrength: Double?

    /// Extracted information from the reference.
    public var informationExtracted: Double?

    enum CodingKeys: String, CodingKey {
        case image
        case description
        case strength
        case secondaryStrength = "secondary_strength"
        case informationExtracted = "information_extracted"
    }
}

// MARK: - Extra Passthrough Testing

/// Experimental/debug parameters passed through for testing.
public struct ExtraPassthroughTesting: Codable, Sendable, Equatable {
    /// Override prompt (null uses main prompt).
    public var prompt: String?

    /// Override unconditional prompt.
    public var uc: String?

    /// Hide debug overlay in output.
    public var hideDebugOverlay: Bool?

    /// R parameter.
    public var r: Double?

    /// Eta parameter for stochastic sampling.
    public var eta: Double?

    /// Negative momentum value.
    public var negativeMomentum: Double?

    /// Director reference images for testing.
    public var directorReferenceImages: [String]?

    /// Director reference descriptions for testing.
    public var directorReferenceDescriptions: [String]?

    /// Extracted information from director references.
    public var directorReferenceInformationExtracted: [Double]?

    /// Director reference strengths for testing.
    public var directorReferenceStrengths: [Double]?

    /// Director reference secondary strengths for testing.
    public var directorReferenceSecondaryStrengths: [Double]?

    enum CodingKeys: String, CodingKey {
        case prompt
        case uc
        case hideDebugOverlay = "hide_debug_overlay"
        case r
        case eta
        case negativeMomentum = "negative_momentum"
        case directorReferenceImages = "director_reference_images"
        case directorReferenceDescriptions = "director_reference_descriptions"
        case directorReferenceInformationExtracted = "director_reference_information_extracted"
        case directorReferenceStrengths = "director_reference_strengths"
        case directorReferenceSecondaryStrengths = "director_reference_secondary_strengths"
    }
}

// MARK: - Parsing Extensions

extension NovelAICommentMetadata {
    /// Parses the Comment JSON string into a typed `NovelAICommentMetadata` instance.
    ///
    /// - Parameter jsonString: The raw JSON string from the Comment field.
    /// - Returns: A parsed `NovelAICommentMetadata` instance.
    /// - Throws: `NovelaiImageMetadataParserError.commentJSONInvalid` if parsing fails.
    public static func parse(from jsonString: String) throws -> NovelAICommentMetadata {
        guard let data = jsonString.data(using: .utf8) else {
            throw NovelaiImageMetadataParserError.commentJSONInvalid
        }
        return try parse(from: data)
    }

    /// Parses JSON data into a typed `NovelAICommentMetadata` instance.
    ///
    /// - Parameter data: The raw JSON data.
    /// - Returns: A parsed `NovelAICommentMetadata` instance.
    /// - Throws: `NovelaiImageMetadataParserError.commentJSONInvalid` if parsing fails.
    public static func parse(from data: Data) throws -> NovelAICommentMetadata {
        let decoder = JSONDecoder()
        do {
            return try decoder.decode(NovelAICommentMetadata.self, from: data)
        } catch {
            throw NovelaiImageMetadataParserError.commentJSONInvalid
        }
    }

    /// Parses the Comment field from extracted metadata into a typed instance.
    ///
    /// - Parameter metadata: The metadata dictionary from `extractMetadata`.
    /// - Returns: A parsed `NovelAICommentMetadata` instance, or `nil` if no Comment field.
    /// - Throws: `NovelaiImageMetadataParserError.commentJSONInvalid` if parsing fails.
    public static func parse(from metadata: [String: Any]) throws -> NovelAICommentMetadata? {
        guard let comment = metadata["Comment"] as? String else { return nil }
        return try parse(from: comment)
    }
}
