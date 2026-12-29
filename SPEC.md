# PDKKit specification

## Tool and agent responsibility

PDKKit discovers, reads, checks and compares process design kits. Its caller, an
agent or a person, chooses the PDK, the acceptance conditions and the next step.
The package stays fully useful to a developer when no agent exists.

| Subject | Caller decides | PDKKit returns |
|---|---|---|
| Discovery | Search roots, manifest names and required process | Candidates, or the roots and files that could not be read |
| Validation and corpus | PDK reference, required roles and corners, enabled checks, capture budget | Verdict and findings with code, severity, entity and measured facts |
| View and rule-deck inspection | Asset, format and expected names | Observed names, layers, tables and what is absent |
| Oracle comparison | PDK reference and expectation | Expected and observed value of every mismatch |
| Profiles | Authoring inputs, sources, corners, policy and budget | A definition compiled from those inputs, a plan, an admission or a typed failure |

`profile propose` compiles a definition from the caller's explicit authoring
document. It chooses no PDK, corner, source or policy.

### Corrections of defective input

A finding states a fact. `suggestedActions` holds at most one entry, and only
when the caller's request, manifest, view, deck, suite or expectation violates
its contract: malformed text, a missing or invalid field, an undefined
reference, a missing or unreadable file, an unsupported schema or format, or an
identity that differs from its declaration. When a capture limit refuses input,
the entry names that `captureBudget` field and no value.

It is empty for:

- a mismatch between two valid inputs, such as a mapped name absent from a view;
- an oracle or corpus result that differs from the expectation;
- a construct that this package does not support;
- cancellation, cleanup failure, and failure of an inspector or external provider.

Actions inside an external inspector's result are cleared, because this package
cannot establish that they only correct input. Its other fields are unchanged.

Findings and limitations never advise the caller to rerun, inspect, review, use
another tool or parser, or attach evidence. The message carries the observed fact.

### Operations

`PDKOperation` names only operations with an engine and a `pdkkit-cli` command.
No operation claims qualification, human approval or another product's state.

### Acceptance

| Contract | Verification |
|---|---|
| View, oracle, corpus and provider findings return facts and no correction | `PDKToolResponsibilityTests` |
| Every finding in failed validation output has at most one correction, and it names defective input | `PDKToolResponsibilityTests` |
| Identity mismatch and capture-limit refusal name the declaration or the limit only | `PDKToolResponsibilityTests` |
| Actions supplied by an external inspector are cleared and its facts are retained | `PDKExternalBackendTests` |
| Every listed operation ID has a working command | `PDKToolResponsibilityTests` |
