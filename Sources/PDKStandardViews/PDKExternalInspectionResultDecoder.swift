import Foundation
import CircuiteFoundation

public struct PDKExternalInspectionResultDecoder: Sendable {
    public init() {}

    public func decodeStandardView(
        _ data: Data,
        expectedSchemaVersion: Int,
        expectedRunID: String
    ) throws -> PDKStandardViewInspectionResult {
        var result: PDKStandardViewInspectionResult
        do {
            result = try JSONDecoder().decode(
                PDKStandardViewInspectionResult.self,
                from: data
            )
        } catch {
            throw PDKExternalInspectionError.invalidJSON(error.localizedDescription)
        }
        guard result.schemaVersion == expectedSchemaVersion else {
            throw PDKExternalInspectionError.schemaVersionMismatch(
                expected: expectedSchemaVersion,
                actual: result.schemaVersion
            )
        }
        guard result.runID == expectedRunID else {
            throw PDKExternalInspectionError.runIDMismatch(
                expected: expectedRunID,
                actual: result.runID
            )
        }
        // A foreign action cannot be shown to correct only defective input.
        result.diagnostics = result.diagnostics.map(\.withoutSuggestedActions)
        for index in result.payload.findings.indices {
            result.payload.findings[index].suggestedActions = []
        }
        return result
    }

    public func decodeRuleDeck(
        _ data: Data,
        expectedSchemaVersion: Int,
        expectedRunID: String
    ) throws -> PDKRuleDeckInspectionResult {
        var result: PDKRuleDeckInspectionResult
        do {
            result = try JSONDecoder().decode(PDKRuleDeckInspectionResult.self, from: data)
        } catch {
            throw PDKExternalInspectionError.invalidJSON(error.localizedDescription)
        }
        guard result.schemaVersion == expectedSchemaVersion else {
            throw PDKExternalInspectionError.schemaVersionMismatch(expected: expectedSchemaVersion, actual: result.schemaVersion)
        }
        guard result.runID == expectedRunID else {
            throw PDKExternalInspectionError.runIDMismatch(expected: expectedRunID, actual: result.runID)
        }
        // A foreign action cannot be shown to correct only defective input.
        result.diagnostics = result.diagnostics.map(\.withoutSuggestedActions)
        for index in result.payload.findings.indices {
            result.payload.findings[index].suggestedActions = []
        }
        return result
    }
}

private extension DesignDiagnostic {
    /// The same observed facts without the producer's suggested actions.
    var withoutSuggestedActions: DesignDiagnostic {
        DesignDiagnostic(
            code: code,
            severity: severity,
            summary: summary,
            detail: detail,
            subject: subject,
            artifactID: artifactID
        )
    }
}
