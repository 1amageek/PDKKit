# SPICE Profile Inspection Adapter

## Purpose and Scope

Status: implemented with Native macOS behavioral evidence; optional host SwiftPM product/target. Parent:
[PDKKit](../../DESIGN.md). No children; production source is an explicit platform
adapter at the module boundary. Translate the CoreSpice-owned grammar into the
profile admission contract without implementing another include parser.

## Responsibilities and Boundaries

The `PDKSpiceProfileInspection` target depends on PDKCore,
PDKProfileAdmission, PDKSourceCapture and CoreSpiceIO. CoreSpice does not depend
on PDKKit. PDKCore/ProfileAdmission do not import this optional adapter.
The standalone PDK CLI and Xcircuite inject the same native adapter. This adds an
exact CoreSpice package dependency only during implementation and adoption;
CoreSpice's current dependency path is Foundation/SignoffToolSupport, so this
direction introduces no PDK package cycle. Adopt exact revisions without local
path references or hidden overrides.

## Related Designs

| Design | Relationship | Contract Used | Summary | Cautions |
|---|---|---|---|---|
| [PDKKit](../../DESIGN.md) | parent | Standalone host composition | Optional adapter | No UI or flow runtime dependency |
| [Admission](../PDKProfileAdmission/DESIGN.md) | depends on | Source inspecting and dependency resolving | Exact acquisition authority | No arbitrary filesystem resolver |
| [CoreSpiceIO](../../../../Products/CoreSpice/Sources/CoreSpiceIO/DESIGN.md) | depends on | Bounded caller-owned source intake | Loaded deck and capture inventory | Existing loadFile alone does not enforce an expected graph |
| [CoreSpiceParserSPICE](../../../../Products/CoreSpice/Sources/CoreSpiceParserSPICE/DESIGN.md) | depends on | Grammar and checked dependency events | Includes/sections/conditionals | Unknown required grammar remains blocked |
| [Standard inspection](../PDKStandardViews/StandardInspection/DESIGN.md) | coordinates with | Structural inspection versus profile admission | Handwritten SPICE intake migration | Names/counts do not prove a closed graph |

## Architecture

```text
captured PDK source + explicit section/context
    -> CoreSpiceIO caller-owned source intake
         -> same SPICE grammar + contextual resolver adapter
              -> PDKProfileDependencyResolving -> checked child capture
    -> parsed facts + ordered dependency events + capture inventory
    -> PDKProfileSourceFacts checked by admission
```

## Contracts and Invariants

The adapter conforms directly to PDKProfileSourceInspecting. It translates exact
captures through bounded checked Span admission to owned source documents, retaining
an occurrence-to-PDK-input table distinct from the immutable content/source keys. A diagnostic
filename is not materialization authority. A custom SPICEContextualFileResolver delegates
include/library operations exclusively to the admission resolver. Do not use
LocalFileResolver or the current filesystem search inside exact profile admission.

Reuse CoreSpice's parser, library-section projection, lexical model precedence
and conditional evaluation. Join grammar-owned dependency events to full expected
references/source keys. Capture ordinals and host paths are not canonical graph
identity. Every active include and external lib is represented; local lib sections
are selection facts. Unknown conditional selection blocks. Repeated nonrecursive
includes reuse bytes while preserving separate lexical occurrences.

Report actual model names/types/parameters, subcircuit names/ordered ports and
section facts from parser-owned IR, retaining occurrence-linked origins. A model
declaration does not declare terminals; do not synthesize them from device type. Do not copy expression evaluation or model physics into PDKKit.
Existing CoreSpice failures on adopted foundry grammar remain blocked; static
source inventory does not prove parser or numerical success.

## Runtime Flows

Translate captured root -> selected context -> parse with exact resolver and
shared accounting -> check parser/resolver failure and required coverage -> retain
source/dependency evidence -> emit facts. Recorded resolution failure cannot be
swallowed into successful empty IR.

## State, Ownership, and Lifecycle

One call owns parser state and the source-key table. Admission retains bytes.
Text/section projections and parser storage are charged to the same resource
owner. Scoped copies at the String-based parser boundary are reserved and
measured; this design makes no zero-copy claim. Async closure is admission-owned.

## Failure, Concurrency, and Constraints

Preserve typed cause and source location. Parser-owned work/cancellation checks
occur between bounded chunks and expansions. The adapter cannot reset duration
or byte/work counters. Required unavailable parsing blocks instead of falling
back to the handwritten structural inspector.

## Verification and Change Impact

Planned owner: `PDKSpiceProfileInspectionTests`, using the actual parser and
temporary files for nested include, external/local lib, selected section,
inactive/unknown conditionals, repeated inclusion, cycle, changed/missing/
undeclared child, physical source location and cumulative budget/cancellation.
Include supported and unsupported literal sources. CoreSpice owns its source
intake/events; standalone CLI and consumer composition follow after both pass.


### Bounded lower-contract composition

The exact lower requirements are owned by
[Parser](../../../../Products/CoreSpice/Sources/CoreSpiceParser/DESIGN.md#bounded-contextual-source-contract),
[ParserSPICE](../../../../Products/CoreSpice/Sources/CoreSpiceParserSPICE/DESIGN.md#bounded-profile-grammar)
and [IO](../../../../Products/CoreSpice/Sources/CoreSpiceIO/DESIGN.md#bounded-profile-source-intake).
Existing post-await event/count-only APIs do not meet this assumption.

Proposed concrete provider: `LocalPDKSpiceProfileInspector`, conforming directly to
PDKProfileSourceInspecting. Constructor fixes parser/policy identity, explicit
parser configuration with include resolution enabled and source/hash chunk policy.
Disabled include resolution is rejected rather than publishing a leaf source. It offers no arbitrary root
parameter/environment argument: the first native adapter uses empty root initial
parameters. Core derives that actual entry fingerprint and compares it to the
input context's required initialPreprocessingIdentity before parsing. Policy and
initial environment are separate checked authorities. Definition schema is owned
by [Profile](../PDKCore/Profile/DESIGN.md), not this adapter.

The resolver receives Core-created immutable contextual requests before await.
It joins the parent occurrence to the exact owned PDK input, maps the original
physical offset/ordinal/directive/route/requested child section and actual child
entry identity to PDKProfileDependencyRequest, then delegates only to the admission
resolver. Register the returned input and fresh child occurrence before returning
a checked owned document. The same Core environment snapshot enters child parsing.
A full-file include has nil child section even when parent has a selected section.
Repeated content reuses PDK capture ownership while preserving distinct occurrences,
origins and ordered events. No expected graph is invented before grammar traversal.

The native bridge forwards work/check calls to shared parserWork/deadline/cancel,
actual lower hashing to hashedBytes, and lower storage reservations to liveOwnedBytes
or temporaryBytes. The trusted bridge constructs lower reservation receipts from
its existing admitted token and release callback; this grants no source/result
authority. It never forwards synthetic sourceBytes as a filesystem read:
PDKSourceCapture already owns actual reads/pages/open handles. It maps resource
failures without losing their typed cause. Copies at Span-to-text, projection,
lexer/AST/transforms and output boundaries reserve their concrete managed logical
extent before work. No token-to-byte multiplier, RSS claim or new allocator is used.

One call owns the occurrence table and lower results. Async acquisition is already
supported; no blocking bridge, detached task or independently scheduled resolver is
required. Any registry/shared state uses actor or Mutex with callbacks outside locks.
Lower parsed owners remain alive while all PDKProfileSourceFacts arrays/strings are
copied by their existing checked accounting constructor. Release lower temporary
and result storage after that copy; returned facts retain their own reservations
and actual PDK inputs. Refused parsing publishes no facts, and awaited acquisition
cleanup completes before the failure leaves the call.

### First native capability boundary

Use the same grammar and existing conditional evaluator. Preserve parameter-only
child inheritance and whole-parent preprocessing before I/O; do not inherit parent
functions/header scope or re-evaluate parent branches after child merge. Source
preprocessing evidence reports actual active/inactive/unresolved decisions.
Unresolved active conditions or lost required meaning fail explicitly.

Complete source PVT is unavailable in the current parser and cannot be derived
from a section, expected corner or manifest. Required source PVT fails typed.
Only Core-owned, explicitly observed constant TEMP/TNOM can initially be emitted;
expression-dependent temperature remains typed unsupported until a bounded
Core-owned projection is implemented. No SPICEAnalysisOptions.resolve fallback
runs under this bounded path, and its absent-value defaults are not source facts.
Model TNOM, circuit nominal temperature and operating TEMP remain different facts.
Physical range/required-coverage checks belong to admission/domain owners.

A fixed backend may explicitly reject Unicode normalization or another operation
that cannot provide cooperative bounded processing. Refusal is a named capability,
not ASCII re-interpretation or fallback to unaccounted parsing. Valid supported
syntax keeps ordinary CoreSpice meaning. Syntax acceptance does not establish
numerical/foundry qualification.

Proof adds actual parent/child environment identity (empty root and inherited
parameters), selected-parent/full-child nil section, same-content repeated origins,
capacity refusal before copy/COW, TEMP versus TNOM, required source-PVT/expression
refusal and final-copy facts lifetime to the existing planned graph fixtures.
Lower contracts must pass first. Build affected products on one frozen native
snapshot, separate build/runtime timeouts, then verify only upper composition;
do not repeat numerical/CLI/GPU qualification as source-intake evidence.

### Native adapter implementation boundary

`LocalPDKSpiceProfileInspector` uses the public CoreSpiceIO profile grammar.
`PDKSpiceResourceBridge` forwards actual work and hashed bytes into the same
PDK accountant, and retains each PDK reservation in a lower receipt callback.
The sourceBytes notification only checks cancellation: capture already charged
actual reads; it is not a second filesystem read.

`PDKSpiceOccurrenceResolver` owns an accounted occurrence/input/document table in
an actor. Each occurrence has a unique admitted diagnostic filename; this is
only a correlation token for Core-owned physical line/column evidence, never
source authority. Child input registration happens before returning the child
document. Exact source keys and full references remain acquisition authority.
Resolver failures remain recorded by the invocation resolver and are rethrown by
admission before the inspector failure is wrapped.

Parser and document owners survive through the checked upper facts copy. Every
intermediate array uses admitted concrete temporary capacity. Raw model names,
ports, sections and diagnostic text retain their lower owner until their checked
copy. Unavailable source PVT and expression-dependent temperatures fail explicitly.
No analysis defaults or model terminal synthesis enter source facts.

## Candidate Graph Discovery

`PDKSpiceCandidateDiscovering` is a separate draft-only entrypoint. Its request
owns authorized roots, candidate source bindings, ordered search routes and an
ordered list of explicitly selected entry contexts. Bindings identify logical
routes and descriptor/backing availability; they do not assert a known digest
or an expected edge graph. The provider discovers observed references through
`PDKLocalSourceDiscovering` and the existing shared accountant. No temporary
exact definition or admitted PDK input is fabricated to enter parsing.

```text
approved candidate bindings + ordered entry contexts
    -> bounded local discovery + retained capture cache
        -> Core empty preprocessing environment and ordinary parseProfile
            -> contextual request before child acquisition
                -> approved parent-relative / ordered search-route lookup
                -> actual discovered child + fresh occurrence
    -> ordered observed dependencies + sources + per-occurrence coverage
        -> caller-owned checked definition construction
```

The provider owns actual initial environment identity and all child entry
identities, physical offsets, local statement ordinals and global lexical edge
order. Each entry begins in the same actual empty environment; all entries share
one accountant, one unique-source cache and one global occurrence/edge sequence.
Repeated entry/include contexts keep distinct occurrences while sharing captures.
The CLI consumes the observed graph and does not invent parser evidence.

Each source key owns one descriptor, optional asset and root/relative-path/budget
binding; repeated bindings may add distinct routes only with identical ownership.
A route resolving to two keys is ambiguous and refuses. Child resolution applies
parent-relative lookup first, then the explicit ordered search routes, matching
exact admission policy. Absolute, backslash, tilde and escaping routes refuse;
unknown paths never fall through to arbitrary filesystem search. Context cycles
are checked against the actual ancestry before acquisition.

Actor state owns captures, occurrences, pending ordered edges and parsed evidence.
Every table/route normalization/output copy reserves concrete managed capacity
before allocation. Root acquisition and child depth/edge/expansion counters use
the same invocation accounting owner. Source discovery completes its awaited
cleanup before return or failure. The provider never closes the caller's owner.
Result copies share retained checked captures/text/evidence receipts; raw output
extraction transfers backing-lifetime responsibility to the caller. The result
is draft evidence only and cannot establish admission, engine support or a claim.

Unknown conditional meaning, unsupported bounded grammar, source/discovery failure,
route refusal, cancellation or quota failure produces a typed error and no graph.
Syntax diagnostics use the existing checked neutral diagnostic copy while the
Core failure remains retained. Per-occurrence inactive coverage uses Core-owned
physical location projection. Model/PVT interpretation stays with exact inspection.

Verification owner: `SpiceCandidateDiscoveryTests` in the dedicated adapter test
product. Proof covers real nested/repeated/conditional/external-library discovery,
multiple selected entry contexts with one global edge order, approved search and
alias routes, unknown/escape/ambiguity/conflicting backing/cycle refusal, parser
syntax location, shared read/hash/work quota, cancellation and final-copy lifetime.
Prior exact-adapter proof is reused; only new candidate state and its shared bridge
assumptions require verification.

### Initial Identity Without a SPICE Entry

`PDKSpiceCandidateDiscovering.initialPreprocessingIdentity(resources:)` returns
`PDKSpiceInitialPreprocessingIdentity`, retaining the actual Core-owned empty
`SPICEPreprocessingEnvironment` under the provider's same policy/configuration.
It performs fingerprint work and checked storage admission through the same
bridge, without source acquisition or parsing. A proposal containing only other
formats can use this checked initial identity; it does not manufacture an empty
SPICE graph or weaken candidate discovery's nonempty SPICE-entry requirement.
The caller keeps the handle alive while consuming its raw String in bounded
construction/serialization. Last copied handle release ends the Core receipts.
Resource refusal and cancellation retain the candidate error contract. One
focused candidate method owns actual identity equivalence, zero read work,
shared cumulative accounting/cancellation and last-copy lifetime proof.

## Current profile temperature admission

The pinned CoreSpice parser accepts one scalar or an ordered list of finite
literal temperatures. A mixed expression and literal list must retain the
parser diagnostic, source key and physical line. Discovery may propose a
valid list. PDKSpiceFactProjection accepts only an observed numeric scalar,
so admission of a list must return unsupported semantics without a claim.
No temperature is selected implicitly. SpiceProfileRefusalTests and
ProfileExactAdoptionCLITests exercise both boundaries.

## Historical Core07C Exact Adoption

The adopted CoreSpice revision preserves the public parseProfile/contextual source
and raw ParsedModel interfaces used by this adapter. PDK retains exact source
references, declaration origins and observed model values; it does not invoke
numerical diode preparation or convert inventory into execution eligibility.
Supported SPICE/Liberty standard inspection remains a separate public scope;
Liberty checked profiles still use the injected Timing-owned inspector.

The lower [ParserSPICE diode/scalar-temperature contract](../../../../Products/CoreSpice/Sources/CoreSpiceParserSPICE/DESIGN.md#designed-diode-source-admission)
owns named diode assignments and one scalar TEMP value. A located refusal from
that lower grammar is propagated as lower capability/syntax evidence, not used
to redefine PDK standard-view coverage or claim that full process semantics are
implemented. Existing raw unused/binned model inventory remains supported.

Acceptance exercises exact diode model values/origins through the public admitted
profile, actual profile propose/admit/replay with exact retained sources, actual
standalone SPICE/Liberty inspect-view values/source identities, and located lower
scalar-temperature refusal. Native macOS evidence uses normal exact dependencies;
Core-owned numerical execution and Xcircuite injected-Liberty/Host composition
remain independently owned consuming proofs.

### Exact Transient-Correctness Dependency Adoption

The package adopts the CoreSpice checked variable-step LTE and preferred-method
contract through its exact manifest revision. This adapter uses only the public
profile parser, preprocessing, parsed-source, and resource-accounting contracts,
which remain compatible. It does not construct transient options, select an
integration method, prepare simulations, or execute numerical analyses; no PDK
caller migration or parser-identity change follows from this adoption. The lower
[IO method contract](../../../../Products/CoreSpice/Sources/CoreSpiceIO/DESIGN.md#preferred-transient-integration-method)
owns the renamed public field and its execution meaning.

Verification builds the existing test bundle on the normal exact source-control
graph and executes the four SPICE adapter suites for admitted facts, candidate
discovery, lower refusal, and resource ownership. Building other test targets to
link that bundle does not establish their runtime coverage. Local Git mirrors of
committed revisions are verification availability, not edited dependencies or
evidence that those commits are published upstream. Numerical correctness and
final consuming-engine integration remain with their existing owners.
