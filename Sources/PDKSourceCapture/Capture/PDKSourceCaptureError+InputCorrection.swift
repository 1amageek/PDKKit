import CircuiteFoundation

extension PDKSourceCaptureError {
    /// Returns the correction for a defect of the supplied artifact, or the name of the capture limit that refused it.
    ///
    /// - Parameter budget: The budget the caller supplied, or `nil` when the default policy applied.
    /// - Returns: `nil` for cancellation, cleanup, backend and accounting failures.
    public func inputCorrection(budget: ArtifactAccessBudget?) -> String? {
        switch self {
        case .digestMismatch, .access(.contentDigestMismatch):
            return "supply_artifact_matching_declared_digest"
        case .byteCountMismatch, .access(.byteCountMismatch):
            return "supply_artifact_matching_declared_byte_count"
        case .invalidLocation:
            return "correct_artifact_location"
        case .root(.invalidRoot), .access(.invalidRoot):
            return "correct_artifact_root"
        case .access(.openFailed), .access(.nonRegularResource), .access(.symlinkTraversal),
             .access(.resourceUnavailable):
            return "provide_readable_artifact"
        case .byteLimitExceeded(let limit, _):
            let totalLimit = budget?.maximumTotalByteCount ?? PDKSourceCapturePolicy.defaultMaximumTotalByteCount
            return limit == totalLimit ? "captureBudget.maximumTotalByteCount" : nil
        case .access(.totalByteLimitExceeded):
            return "captureBudget.maximumTotalByteCount"
        case .pageLimitExceeded, .access(.pageCountLimitExceeded):
            return "captureBudget.maximumPageCount"
        case .workLimitExceeded, .access(.workLimitExceeded):
            return "captureBudget.maximumWorkUnitCount"
        case .deadlineExceeded, .access(.deadlineExceeded):
            return "captureBudget.maximumDurationNanoseconds"
        case .cleanup(let primary, _):
            return primary.inputCorrection(budget: budget)
        case .resource, .discovery, .access, .digest, .root, .invalidPage, .receiptMismatch,
             .cancelled, .sessionCleanup, .invalidTermination:
            return nil
        }
    }
}
