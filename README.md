# PDKKit

PDKKit discovers, validates, and exposes content-addressed process, layer, device,
corner, rule-deck, and standard-view metadata.

## Responsibility

| PDKKit owns | PDKKit does not own |
|---|---|
| PDK manifests, process/library identities, corners, and asset contracts | Canonical DesignDatabase persistence |
| Profile-driven discovery and content verification | DRC/LVS/PEX domain execution |
| Layer/device metadata and coherent standard-view validation | Workspace mount/provider selection |
| Typed diagnostics, capability reports, and CLI inspection | Tool qualification, approval, or release authorization |

`PDKDesignDatabaseIntegration` and
`StandardCellLibraryDesignDatabaseIntegration` separately persist exact canonical
state. Signoff engines consume rule decks without moving their semantics into PDKKit.

## Public products

| Product group | Role |
|---|---|
| `PDKCore` | Manifest and process/library values |
| `PDKDiscovery` | PDK and asset discovery |
| `PDKValidation` | Content and semantic validation |
| `PDKSourceCapture`, `PDKProfileAdmission`, `PDKSpiceProfileInspection` | Source capture and process-profile checks |
| `PDKStandardViews` | Logic/layout/timing/circuit view coherence |
| `PDKKit` | High-level composition |
| `PDKKitCLICore`, `pdkkit-cli` | CLI surfaces |

## Start here

```bash
swift build
swift run pdkkit-cli --help
```

## Documentation

- [Detailed PDK and CLI reference](docs/reference.md)
- [Design](DESIGN.md)
- [Requirements](REQUIREMENTS.md)
- [Current work](REMAINING_TASKS.md)
