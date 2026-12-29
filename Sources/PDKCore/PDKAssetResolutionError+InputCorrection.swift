extension PDKAssetResolutionError {
    /// The correction for a defective asset declaration or file, or `nil` when resolution failed for another reason.
    public var inputCorrection: String? {
        switch self {
        case .emptyPath, .invalidPath, .outsideManifestRoot:
            "correct_asset_path"
        case .missingFile, .notRegularFile, .unreadableFile:
            "provide_readable_pdk_asset"
        case .byteCountOverflow, .changedDuringReference:
            nil
        }
    }
}
