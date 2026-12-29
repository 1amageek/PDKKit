import CircuiteFoundation
import CircuiteFoundationFoundation
import Foundation
import PDKCore
import PDKKit
import PDKKitCLICore
import PDKSourceCapture
import PDKStandardViews
import PDKValidation
import Testing

/// Verifies that findings state facts and that corrections exist only for defective input.
@Suite("PDK tool responsibility")
struct PDKToolResponsibilityTests {
    @Test("A mapped device absent from a view is a fact without a proposal")
    func absentBindingIsAFact() async throws {
        let fixture = try await copiedFixture { root in
            try replace("nmos", with: "pmos", in: root.appending(path: "cells.lef"))
        }
        defer { fixture.cleanup() }

        let result = try await LocalPDKManifestViewInspector().execute(fixture.viewRequest())
        let finding = try #require(result.payload.findings.first {
            $0.code == "pdk.standard-view.cell-binding-missing"
        })

        #expect(result.status == .blocked)
        #expect(finding.message.contains("nmos"))
        #expect(result.payload.binding?.observedCellNames == ["pmos"])
        #expect(result.diagnostics.allSatisfy { $0.suggestedActions.isEmpty })
    }

    @Test("An oracle mismatch reports both values and no proposal")
    func oracleMismatchIsAFact() async throws {
        let fixture = try await copiedFixture { root in
            try replace("nmos", with: "pmos", in: root.appending(path: "cells.lef"))
        }
        defer { fixture.cleanup() }

        let result = try await LocalPDKOracleComparator().execute(fixture.oracleRequest())
        let mismatch = try #require(result.payload.findings.first { $0.code == "pdk.oracle.value-mismatch" })

        #expect(!result.payload.isValid)
        #expect(mismatch.message.contains("nmos") && mismatch.message.contains("pmos"))
        #expect(mismatch.suggestedActions.isEmpty)
    }

    @Test("A corpus mismatch names the case and no proposal")
    func corpusMismatchIsAFact() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.copyItem(at: PDKTestFixtures.rootURL, to: root)
        defer { remove(root) }
        try replace("nmos", with: "pmos", in: root.appending(path: "valid-pdk/cells.lef"))

        let result = await PDKKitCLI.invoke(arguments: [
            "corpus", "--suite", root.appending(path: "pdk-corpus.json").path, "--root", root.path,
        ])
        let mismatch = try #require(try diagnostics(in: result.standardOutput).first {
            $0["code"] as? String == "pdk.corpus.case-mismatch"
        })

        #expect(result.exitCode == 2)
        #expect((mismatch["detail"] as? String)?.hasPrefix("entity=") == true)
        #expect((mismatch["suggestedActions"] as? [Any])?.isEmpty == true)
    }

    @Test("A failed external provider is reported without advice")
    func providerFailureIsAFact() async throws {
        let fixture = try await BoundCaptureFixture()
        defer { fixture.cleanup() }

        let result = try await ExternalPDKRuleDeckInspector(provider: FailingRuleDeckProvider())
            .execute(fixture.ruleRequest())
        let finding = try #require(result.payload.findings.first)

        #expect(result.payload.findings.count == 1)
        #expect(finding.code == "pdk.external.rule-deck-provider-failed")
        #expect(finding.suggestedActions.isEmpty)
    }

    @Test("Failed validation output names only defective input")
    func validationCorrectionsNameInput() async throws {
        let result = await PDKKitCLI.invoke(arguments: [
            "validate", "--manifest", PDKTestFixtures.validPDKURL.appending(path: "pdk.json").path,
            "--required-corner", "ss-1v6-100c", "--require-asset-identity",
        ])
        let diagnostics = try diagnostics(in: result.standardOutput)
        let actions = diagnostics
            .compactMap { $0["suggestedActions"] as? [[String: String]] }
            .map { $0.compactMap { $0["code"] } }

        #expect(result.exitCode == 2)
        #expect(actions.count == diagnostics.count)
        #expect(actions.allSatisfy { $0.count <= 1 })
        #expect(Set(actions.joined()) == ["add_required_pdk_corner", "declare_asset_digest_and_byte_count"])
        #expect(diagnostics.contains { $0["detail"] as? String == "entity=ss-1v6-100c" })
    }

    @Test("A replaced manifest names its declared identity as the violated contract")
    func identityMismatchNamesDeclaration() async throws {
        let fixture = try await BoundCaptureFixture()
        defer { fixture.cleanup() }
        try replace("PDKKit retained fixture", with: "PDKKit replaced fixture",
                    in: fixture.root.appending(path: "pdk.json"))

        let result = try await LocalPDKValidator().execute(
            PDKValidationRequest(runID: "identity", inputs: [], pdk: fixture.pdk)
        )
        let findings = result.payload.findings

        #expect(result.status == .blocked)
        #expect(findings.map(\.code) == ["pdk.validation.manifest-digest-mismatch"])
        #expect(findings.map(\.suggestedActions) == [["supply_artifact_matching_declared_digest"]])
    }

    @Test("A refused capture names the limit without a value, and cancellation names nothing")
    func refusedCaptureNamesLimit() async throws {
        let fixture = try await BoundCaptureFixture()
        defer { fixture.cleanup() }
        let budget = try ArtifactAccessBudget(
            maximumPageByteCount: 16, maximumTotalByteCount: 16, maximumPageCount: 8,
            maximumWorkUnitCount: 100, maximumDurationNanoseconds: 30_000_000_000
        )

        let refused = try await LocalPDKManifestViewInspector(captureBudget: budget).execute(fixture.viewRequest())
        #expect(refused.payload.findings.map(\.suggestedActions) == [["captureBudget.maximumTotalByteCount"]])

        let cancelled = try await LocalPDKValidator(
            sourceCapturer: PDKFailingSourceCapturer(failure: .cancelled)
        ).execute(PDKValidationRequest(runID: "cancelled", inputs: [], pdk: fixture.pdk))
        #expect(cancelled.status == .cancelled)
        #expect(cancelled.payload.findings.allSatisfy { $0.suggestedActions.isEmpty })
    }

    @Test("The operation list contains exactly the operations with a command")
    func operationsHaveCommands() async {
        let commands: [PDKOperation: String] = [
            .discovery: "discover",
            .validation: "validate",
            .corpusValidation: "corpus",
            .standardViewInspection: "inspect-view",
            .ruleDeckInspection: "inspect-rule-deck",
            .oracleComparison: "oracle",
        ]
        #expect(Set(PDKOperation.allCases.map(\.rawValue)) == [
            "pdk.discover", "pdk.validate", "pdk.validate-corpus",
            "pdk.inspect-standard-view", "pdk.inspect-rule-deck", "pdk.compare-oracle",
        ])
        #expect(Set(commands.keys) == Set(PDKOperation.allCases))
        for command in commands.values {
            let help = await PDKKitCLI.invoke(arguments: [command, "--help"])
            #expect(help.exitCode == 0 && help.standardOutput.contains(command))
        }
        let unknown = await PDKKitCLI.invoke(arguments: ["repair"])
        #expect(unknown.exitCode == 1 && unknown.standardError.contains("Unknown command: repair"))
    }

    private struct FailingRuleDeckProvider: PDKExternalRuleDeckResultProviding {
        /// Represents a provider process that ended without a result.
        enum Failure: Error { case exited }

        func resultData(for request: PDKRuleDeckInspectionRequest) async throws -> Data {
            throw Failure.exited
        }
    }

    /// Copies the valid PDK, applies `change`, and binds the reference to the changed files.
    private func copiedFixture(_ change: (URL) throws -> Void) async throws -> BoundCaptureFixture {
        let fixture = try await BoundCaptureFixture()
        try change(fixture.root)
        return fixture
    }

    private func replace(_ text: String, with replacement: String, in url: URL) throws {
        let original = try String(contentsOf: url, encoding: .utf8)
        let changed = original.replacingOccurrences(of: text, with: replacement)
        try #require(changed != original)
        try changed.write(to: url, atomically: true, encoding: .utf8)
    }

    private func diagnostics(in output: String) throws -> [[String: Any]] {
        let object = try #require(JSONSerialization.jsonObject(with: Data(output.utf8)) as? [String: Any])
        return try #require(object["diagnostics"] as? [[String: Any]])
    }

    private func remove(_ url: URL) {
        do { try FileManager.default.removeItem(at: url) }
        catch { Issue.record("Fixture cleanup failed: \(error)") }
    }
}
