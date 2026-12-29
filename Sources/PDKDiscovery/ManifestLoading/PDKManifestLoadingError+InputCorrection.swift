extension PDKManifestLoadingError {
    /// The correction for a malformed manifest or its source, or `nil` when loading failed for another reason.
    ///
    /// Discovery applies the default capture policy, so no caller budget is named.
    var inputCorrection: String? {
        switch self {
        case .manifest:
            "repair_manifest_json"
        case .source(let error):
            switch error {
            case .access(.openFailed), .access(.nonRegularResource), .access(.symlinkTraversal),
                 .access(.resourceUnavailable):
                "provide_readable_manifest"
            default:
                nil
            }
        case .invalidInput, .discovery, .reference, .cancelled:
            nil
        }
    }
}
