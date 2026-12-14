import CircuiteFoundation
import Foundation
import PDKCore
import PDKKitCLICore
import Testing

@Suite(.timeLimit(.minutes(1)))
struct ProfileExactAdoptionCLITests {
    @Test func diodeDeclarationsSurviveExecutableProfileReplayAndStandardInspection() async throws {
        let executable = try ProfileCLIFixture.executable()
        var fixture = try await ProfileCLIFixture.make(rootSpiceText:
            "* root\n.model m D (is=2p n=1.3 rs=4 cjo=0.5p tnom=30)\nD1 p n m area=2 m=3 temp=25\n.end\n")
        defer { fixture.cleanup() }
        let proposed = try await fixture.execute("propose", executable: executable)
        #expect(proposed.exitCode == 0)
        let definition = try ProfileCLIFixture.field(PDKProfileDefinition.self, name: "definition",
            in: ProfileCLIFixture.envelope(proposed.standardOutput))
        try await fixture.adopt(definition)
        let admitted = try await fixture.execute("admit", executable: executable)
        #expect(admitted.exitCode == 0)
        let claim = try ProfileCLIFixture.field(PDKProfileClaim.self, name: "claim",
            in: ProfileCLIFixture.envelope(admitted.standardOutput))
        #expect(claim.sourceClosure.contains { $0.reference == fixture.sourceReferences["root"] })
        try await fixture.retain(claim)
        let replayed = try await fixture.execute("replay", executable: executable)
        #expect(replayed.exitCode == 0)
        #expect(try ProfileCLIFixture.field(PDKProfileClaim.self, name: "claim",
            in: ProfileCLIFixture.envelope(replayed.standardOutput)) == claim)

        let receipt = try await fixture.execute(arguments: ["inspect-view", "--manifest",
            fixture.root.rootURL.appending(path: "pdk.json").path, "--asset-id", "model", "--format", "spice"],
            executable: executable)
        #expect(receipt.exitCode == 0)
        let result = try JSONDecoder().decode(PDKKitStandardViewOutput.self, from: receipt.standardOutput)
        #expect(result.status == .completed, "\(result.payload.findings)")
        let inspection = try #require(result.payload.inspection?.inspection)
        #expect(inspection.sourceArtifact?.id == fixture.sourceReferences["root"]?.id)
        let model = try #require(inspection.spiceModels.first { $0.name == "m" })
        #expect(model.parameters.contains { $0.name == "is" && $0.numericValue == 2e-12 })
        #expect(model.parameters.contains { $0.name == "tnom" && $0.numericValue == 30 })
    }

    @Test func libertyViewExecutablePreservesNumericFactsAndExactSource() async throws {
        let executable = try ProfileCLIFixture.executable()
        let fixture = try await ProfileCLIFixture.make(jsonOnly: true)
        defer { fixture.cleanup() }
        let text = """
        library (tt) {
          time_unit : "1ns";
          voltage_unit : "1V";
          cell (cell) {
            area : 2.5;
            pin (Y) {
              direction : output;
              timing () {
                related_pin : "A";
                timing_type : combinational;
                cell_rise (scalar) { values ("0.125"); }
              }
            }
          }
        }
        """
        let source = try await fixture.write(Data(text.utf8), name: "timing.lib",
            descriptor: .init(role: .input, kind: .model, format: .liberty))
        let manifest = PDKManifest(processID: "cli-process", version: "1", assets: [
            .init(assetID: "timing", role: .liberty, path: "timing.lib", kind: .model, format: .liberty,
                required: true, sha256: source.reference.digest.hexadecimalValue,
                byteCount: Int64(source.reference.byteCount))], crossViewMappings: [
                    .init(mappingID: "timing-view", view: .liberty, assetID: "timing", logicalNames: ["cell"])])
        _ = try await fixture.write(PDKManifestCodec.encode(manifest), name: "pdk.json",
            descriptor: .init(role: .input, kind: .technology, format: .json))
        let receipt = try await fixture.execute(arguments: ["inspect-view", "--manifest",
            fixture.root.rootURL.appending(path: "pdk.json").path, "--asset-id", "timing", "--format", "liberty"],
            executable: executable)
        #expect(receipt.exitCode == 0)
        let result = try JSONDecoder().decode(PDKKitStandardViewOutput.self, from: receipt.standardOutput)
        #expect(result.status == .completed)
        let inspection = try #require(result.payload.inspection?.inspection)
        #expect(inspection.sourceArtifact?.id == source.reference.id)
        #expect(inspection.sourceArtifact?.descriptor.role == .input)
        #expect(inspection.sourceArtifact?.descriptor.kind.rawValue == "pdk.model")
        #expect(inspection.sourceArtifact?.descriptor.format == .liberty)
        #expect(inspection.libertyCells.first?.area == 2.5)
        #expect(inspection.libertyTimingTables.first?.values == [0.125])
        #expect(inspection.unitDeclarations == ["time_unit": "1ns", "voltage_unit": "1V"])
    }

    @Test func numericTemperatureListCanBeProposedButCannotBeAdmitted() async throws {
        let executable = try ProfileCLIFixture.executable()
        var fixture = try await ProfileCLIFixture.make(rootSpiceText: "* root\n.temp 25 30\n.model m D\n")
        defer { fixture.cleanup() }
        let proposed = try await fixture.execute("propose", executable: executable)
        try #require(proposed.exitCode == 0)
        let draft = try ProfileCLIFixture.envelope(proposed.standardOutput)
        #expect(draft["claim"] == nil || draft["claim"] is NSNull)
        let definition = try ProfileCLIFixture.field(PDKProfileDefinition.self, name: "definition", in: draft)
        try await fixture.adopt(definition)
        let receipt = try await fixture.execute("admit", executable: executable)
        try #require(receipt.exitCode != 0)
        #expect(receipt.standardOutput.isEmpty)
        let refusal = try ProfileCLIFixture.envelope(receipt.standardError)
        #expect(refusal["terminalStatus"] as? String == "blocked")
        #expect(refusal["reason"] as? String == "admission-failure")
        #expect(refusal["claim"] == nil || refusal["claim"] is NSNull)
    }

    @Test func executableRejectsMixedTemperatureListDuringDiscovery() async throws {
        let fixture = try await ProfileCLIFixture.make(rootSpiceText: "* root\n.temp 25 {ambient}\n.model m D\n")
        defer { fixture.cleanup() }
        let receipt = try await fixture.execute("propose", executable: ProfileCLIFixture.executable())
        try #require(receipt.exitCode != 0)
        #expect(receipt.standardOutput.isEmpty)
        let envelope = try ProfileCLIFixture.envelope(receipt.standardError)
        #expect(envelope["terminalStatus"] as? String != "completed")
        #expect(envelope["reason"] as? String != nil)
        #expect(envelope["definition"] == nil || envelope["definition"] is NSNull)
        #expect(envelope["claim"] == nil || envelope["claim"] is NSNull)
    }
}
