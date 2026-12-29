import Foundation
import CircuiteFoundation
import CircuiteFoundationCrypto
import CircuiteFoundationFoundation
import Testing
@testable import PDKCore
@testable import PDKStandardViews

@Suite("PDK external backend result parity")
struct PDKExternalBackendTests {
    @Test("external standard-view results bind through the manifest contract")
    func externalStandardViewResultsBindThroughManifest() async throws {
        let fixture = fixtureURL()
        let manifestURL = fixture.appending(path: "pdk.json")
        let pdk = try await loadPDKReference(for: manifestURL)
        let manifest = try PDKManifestCodec.decode(contentsOf: manifestURL)
        let asset = try #require(manifest.assets.first { $0.assetID == "cells" })
        let resolved = try LocalPDKAssetResolver().resolve(asset, relativeTo: manifestURL)
        let rawRequest = PDKStandardViewInspectionRequest(
            runID: "external-standard-view",
            inputs: [resolved.locator],
            format: .lef,
            assetID: "cells",
            expectedCellNames: ["nmos"],
            projectRootPath: fixture.path
        )
        let localResult = try await LocalPDKStandardViewInspector().execute(rawRequest)
        let resultData = try JSONEncoder().encode(localResult)
        let externalInspector = ExternalPDKStandardViewInspector(
            provider: StaticStandardViewResultProvider(data: resultData)
        )

        let result = try await LocalPDKManifestViewInspector(
            standardInspector: externalInspector
        ).execute(
            PDKManifestViewInspectionRequest(
                runID: rawRequest.runID,
                inputs: [pdk.manifestLocator],
                pdk: pdk,
                assetID: "cells",
                format: .lef,
                projectRootPath: fixture.path
            )
        )

        #expect(result.status == .completed, "\(result.diagnostics)")
        #expect(result.payload.isValid)
        #expect(result.payload.inspection?.parserID == localResult.payload.parserID)
        #expect(result.payload.binding?.mappingID == "lef-cell-view")
        #expect(result.payload.binding?.isValid == true)
    }

    @Test("actions supplied by an external inspector are cleared and its facts are retained")
    func externalActionsAreCleared() async throws {
        let request = try standardViewRequest()
        var supplied = try await LocalPDKStandardViewInspector().execute(request)
        supplied.payload.findings.append(PDKValidationFinding(
            severity: .warning, code: "tool.note", message: "Layer M9 is unused.", entity: "M9",
            suggestedActions: ["approve_pdk"]
        ))
        supplied.diagnostics.append(DesignDiagnostic(
            code: try DiagnosticCode(rawValue: "tool.note"), severity: .warning, summary: "Layer M9 is unused.",
            suggestedActions: [SuggestedAction(code: "approve_pdk", summary: "Approve the PDK.")]
        ))
        let data = try JSONEncoder().encode(supplied)
        #expect(String(decoding: data, as: UTF8.self).contains("approve_pdk"))

        let result = try await ExternalPDKStandardViewInspector(
            provider: StaticStandardViewResultProvider(data: data)
        ).execute(request)
        let finding = try #require(result.payload.findings.first { $0.code == "tool.note" })
        #expect(finding.message == "Layer M9 is unused.")
        #expect(finding.entity == "M9")
        #expect(result.payload.findings.allSatisfy { $0.suggestedActions.isEmpty })
        #expect(result.diagnostics.contains { $0.summary == "Layer M9 is unused." })
        #expect(result.diagnostics.allSatisfy { $0.suggestedActions.isEmpty })
    }

    @Test("external standard-view schema and run mismatches are blocked")
    func externalStandardViewContractMismatchesAreBlocked() async throws {
        let request = try standardViewRequest()
        let localResult = try await LocalPDKStandardViewInspector().execute(request)

        var wrongSchema = localResult
        wrongSchema.schemaVersion = 999
        let schemaResult = try await ExternalPDKStandardViewInspector(
            provider: StaticStandardViewResultProvider(data: try JSONEncoder().encode(wrongSchema))
        ).execute(request)
        #expect(schemaResult.status == .blocked)
        #expect(schemaResult.payload.findings.contains {
            $0.code == "pdk.external.standard-view-contract-mismatch"
        })

        let externalLog = try makeArtifactBinding(
            artifactID: "external-log",
            path: "external.log",
            kind: .report,
            format: .text,
            sha256: String(repeating: "a", count: 64),
            byteCount: 3
        )
        let wrongRun = try PDKStandardViewInspectionResult(
            schemaVersion: localResult.schemaVersion,
            runID: "unexpected-run",
            status: localResult.status,
            diagnostics: localResult.diagnostics,
            artifacts: [externalLog.reference],
            provenance: localResult.provenance,
            payload: localResult.payload
        )
        let runResult = try await ExternalPDKStandardViewInspector(
            provider: StaticStandardViewResultProvider(data: try JSONEncoder().encode(wrongRun))
        ).execute(request)
        #expect(runResult.status == .blocked)
        #expect(runResult.payload.findings.contains {
            $0.code == "pdk.external.standard-view-contract-mismatch"
        })
        #expect(runResult.artifacts == [externalLog.reference])
    }

    @Test("external standard-view malformed data remains structured")
    func externalStandardViewMalformedDataIsStructured() async throws {
        let request = try standardViewRequest()
        let result = try await ExternalPDKStandardViewInspector(
            provider: StaticStandardViewResultProvider(data: Data("not-json".utf8))
        ).execute(request)

        #expect(result.status == .failed)
        #expect(result.payload.isValid == false)
        #expect(result.payload.findings.contains {
            $0.code == "pdk.external.standard-view-contract-mismatch"
        })
        #expect(result.payload.limitations.contains {
            $0.contains("typed result boundary")
        })
    }

    @Test("external standard-view source references are bound to requested inputs")
    func externalStandardViewSourceReferenceMismatchIsBlocked() async throws {
        let request = try standardViewRequest()
        var tampered = try await LocalPDKStandardViewInspector().execute(request)
        var inspection = try #require(tampered.payload.inspection)
        inspection.source = try makeArtifactLocator(
            path: "tampered.lef",
            kind: inspection.source.kind,
            format: inspection.source.format,
            role: inspection.source.role
        )
        tampered.payload.inspection = inspection

        let result = try await ExternalPDKStandardViewInspector(
            provider: StaticStandardViewResultProvider(data: try JSONEncoder().encode(tampered))
        ).execute(request)

        #expect(result.status == .blocked)
        #expect(result.payload.findings.contains {
            $0.code == "pdk.external.standard-view-contract-mismatch"
        })
    }

    @Test("external rule-deck results preserve PDK digest binding")
    func externalRuleDeckResultsPreservePDKDigestBinding() async throws {
        let fixture = fixtureURL()
        let manifestURL = fixture.appending(path: "pdk.json")
        let pdk = try await loadPDKReference(for: manifestURL)
        let request = PDKRuleDeckInspectionRequest(
            runID: "external-rule-deck",
            inputs: [pdk.manifestLocator],
            pdk: pdk,
            assetID: "rules",
            projectRootPath: fixture.path
        )
        let localResult = try await LocalPDKRuleDeckInspector().execute(request)
        let resultData = try JSONEncoder().encode(localResult)
        let valid = try await ExternalPDKRuleDeckInspector(
            provider: StaticRuleDeckResultProvider(data: resultData)
        ).execute(request)
        #expect(valid.status == .completed, "\(valid.diagnostics)")
        #expect(valid.payload.isValid)
        #expect(valid.payload.pdkDigest == pdk.digest)
        #expect(valid.payload.observedLayerIDs == ["active", "metal1"])
        #expect(valid.payload.sourceArtifact?.digest.algorithm == .sha256)

        var wrongDigest = localResult
        wrongDigest.payload.pdkDigest = "wrong-pdk-digest"
        let blocked = try await ExternalPDKRuleDeckInspector(
            provider: StaticRuleDeckResultProvider(data: try JSONEncoder().encode(wrongDigest))
        ).execute(request)
        #expect(blocked.status == .blocked)
        #expect(blocked.payload.findings.contains {
            $0.code == "pdk.external.rule-deck-contract-mismatch"
        })

        var wrongReference = localResult
        var wrongPayload = wrongReference.payload
        if let reference = wrongPayload.reference {
            wrongPayload.reference = try makeArtifactLocator(
                path: "tampered.deck",
                kind: reference.kind,
                format: reference.format,
                role: reference.role
            )
        }
        wrongReference.payload = wrongPayload
        let referenceBlocked = try await ExternalPDKRuleDeckInspector(
            provider: StaticRuleDeckResultProvider(data: try JSONEncoder().encode(wrongReference))
        ).execute(request)
        #expect(referenceBlocked.status == .blocked)
        #expect(referenceBlocked.payload.findings.contains {
            $0.code == "pdk.external.rule-deck-contract-mismatch"
        })
    }

    @Test("external rule-deck results require canonical artifact identity")
    func externalRuleDeckCanonicalArtifactMismatchIsBlocked() async throws {
        let fixture = fixtureURL()
        let manifestURL = fixture.appending(path: "pdk.json")
        let pdk = try await loadPDKReference(for: manifestURL)
        let request = PDKRuleDeckInspectionRequest(
            runID: "external-rule-deck-artifact",
            inputs: [pdk.manifestLocator],
            pdk: pdk,
            assetID: "rules",
            projectRootPath: fixture.path
        )
        var tampered = try await LocalPDKRuleDeckInspector().execute(request)
        tampered.payload.sourceArtifact = nil

        let result = try await ExternalPDKRuleDeckInspector(
            provider: StaticRuleDeckResultProvider(data: try JSONEncoder().encode(tampered))
        ).execute(request)

        #expect(result.status == .blocked)
        #expect(result.payload.findings.contains {
            $0.code == "pdk.external.rule-deck-contract-mismatch"
        })
    }

    @Test("external standard-view results require canonical artifact identity")
    func externalStandardViewCanonicalArtifactMismatchIsBlocked() async throws {
        let request = try standardViewRequest()
        var tampered = try await LocalPDKStandardViewInspector().execute(request)
        var inspection = try #require(tampered.payload.inspection)
        inspection.sourceArtifact = nil
        tampered.payload.inspection = inspection

        let result = try await ExternalPDKStandardViewInspector(
            provider: StaticStandardViewResultProvider(data: try JSONEncoder().encode(tampered))
        ).execute(request)

        #expect(result.status == .blocked)
        #expect(result.payload.findings.contains {
            $0.code == "pdk.external.standard-view-contract-mismatch"
        })
    }

    private func standardViewRequest() throws -> PDKStandardViewInspectionRequest {
        let fixture = fixtureURL()
        let fileURL = fixture.appending(path: "cells.lef")
        let data = try Data(contentsOf: fileURL)
        let reference = try makeArtifactBinding(
            artifactID: "cells",
            path: fileURL.path,
            kind: .technology,
            format: .lef,
            sha256: try SHA256ContentDigester().digest(data: data, using: .sha256).hexadecimalValue,
            byteCount: Int64(data.count)
        )
        return PDKStandardViewInspectionRequest(
            runID: "external-standard-view-contract",
            inputs: [reference.locator],
            format: .lef,
            assetID: "cells"
        )
    }

    private func fixtureURL() -> URL {
        PDKTestFixtures.validPDKURL
    }
}

private struct StaticStandardViewResultProvider: PDKExternalStandardViewResultProviding {
    let data: Data

    func resultData(for request: PDKStandardViewInspectionRequest) async throws -> Data {
        data
    }
}

private struct StaticRuleDeckResultProvider: PDKExternalRuleDeckResultProviding {
    let data: Data

    func resultData(for request: PDKRuleDeckInspectionRequest) async throws -> Data {
        data
    }
}
