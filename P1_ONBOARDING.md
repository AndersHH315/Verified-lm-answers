# Project 1 onboarding: Evidence-grounded and rule-verified LLM answers over a provenance-annotated knowledge graph

**Marks:**
- **[R]** is a public standard in the reading list (§10).
- **[V]** is checked against the public page named.
- **[I]** is an inference or a recommendation of ours.
- Unmarked statements about the store and the data describe SIFRA's implementation and the model's vocabulary as supplied in your environment. Unmarked statements about the rules host describe the course rules host you get.

**Change note, v06:** §4 now says that the rules host you get reports, for every deduction, its rule, its matched premises and the sets stating each input premise. §1, §2, §5, §6, §7 and §9 are adjusted so that checking those premises stays your task.

**Change note, v05:** §1 says you run your own small local model, and §8 is adjusted to fit it; nothing else changed.

**Change note, v04:** §6 adds one sentence on when a field is SUPERSEDED and when it is INSUFFICIENT; nothing else changed.

## 1. What you are building

You will build a **tracing and verification layer** around a local LLM that answers questions about a synthetic steel product-passport graph. You will then measure how much each level of checking reduces unsupported claims and improves abstention.

Your system will:
- **read with the graph name kept**, so that every fact still carries the identity of the assertion set it came from;
- **record a trace for every answer**;
- **check each claim at three levels** (§5);
- **abstain** when the evidence is insufficient or in conflict (§6).

You get, frozen on day 1:
- a triple store (Fuseki with TDB2) loaded with the synthetic data;
- the generator's output: the data, its seed and the ground truth;
- the course rules host, which runs the course rule pack and reports each deduction's premises (§4).

**The model is your own.** You run a small local model on your own machine, for example a small Qwen model that runs on CPU, served through any OpenAI-compatible local server [I]. An API endpoint may be provided later; until then, plan for the local model.

Access control is out of scope. Every question comes with the evidence set you may use.

## 2. RDF, named graphs as assertion sets, and SPARQL with `GRAPH ?g`

**RDF** describes data as triples `subject predicate object`, where subjects and predicates are IRIs [R: RDF 1.1 Concepts]. **TriG** writes several graphs in one file: each block `<graph-name> { … }` is a **named graph** [R: TriG].

In SIFRA, **one accepted submission is one named graph, called an assertion set**. The graph's name is the set's IRI, and the graph holds both the data and the set's own provenance. A set is **immutable**: a change is a new set that is `prov:wasRevisionOf` the old one.

A set's IRI looks like `urn:example:store:as:<uuid>` in the synthetic data.

**Read with the graph name.** A plain query over the default graph loses which set a fact came from. Always bind `?g`:

```sparql
PREFIX dst: <https://example.org/vocab/demo-steel#>
PREFIX env: <https://w3id.org/sifra/model/env#>
SELECT ?g ?amount WHERE {
  GRAPH ?g {
    <https://example.org/01/09900003000018/10/HEAT-0001> dst:recycledContent ?q .
    ?q env:amount ?amount .
  }
}
```

[R: SPARQL 1.1 Query]

**A trap to avoid.** When you fetch sets from the store to send to the rules host (§4), keep each set as its own named graph. A query such as `SELECT DISTINCT ?s ?p ?o WHERE { GRAPH ?g { ?s ?p ?o } }` drops `?g` and loses which set each triple came from. The rules host refuses a request with triples in the default graph. Your verifier must keep `?g` throughout.

**The same triple can appear in more than one set** [I]. Among the sets you send, the rules host lists every set that states an input premise (§4). Your own mapping from triples to sets must do the same. Decide how your checks treat a triple stated in more than one set, for example in one current set and one superseded set [I].

## 3. The provenance each set carries

The store's ingestion gateway writes these statements for every set, with the evidence-category exception below; the generator writes the same shape:

| About | Statements |
|---|---|
| the set | `a sprov:AssertionSet, prov:Entity`; `sprov:setKind` (`sprov:Data`, `sprov:Derived`, …); `dcterms:conformsTo` (the vocabulary versions); `prov:wasGeneratedBy` (its ingestion); `prov:generatedAtTime`; `prov:wasAttributedTo` (the submitting connector); `sprov:payloadHash`; `prov:hadPrimarySource` (the source document); `prov:wasRevisionOf` (if it supersedes a set); `prov:wasDerivedFrom` (its input sets, if derived); `sprov:declassification` (if declassified); `sprov:evidenceCategory` |
| the ingestion `<set>#ingestion` | `a sprov:Ingestion, prov:Activity`; `prov:wasAssociatedWith` (the gateway); `prov:used <set>#payload`; `prov:endedAtTime` |
| the connector | `a sprov:Connector, prov:SoftwareAgent`; `prov:actedOnBehalfOf` (an opaque organisation IRI) |
| the source | `a prov:Entity`; `sprov:contentHash` |
| a derivation (derived sets) | the source is `prov:wasGeneratedBy` a `sprov:SourceActivity` with start and end times and `prov:used` for: the input sets, the vocabulary versions (`sprov:VocabularyVersion`) and the rule set (`sprov:RuleSet`, with `dcat:version` and `sprov:contentHash`) |

**Evidence category.** The gateway writes it only for a set that declares prov 0.3.0, from the set's kind: data and correspondence sets get `sprov:category-source-stated`, derived sets `sprov:category-rule-derived`, and vocabulary and bridge sets get none. All the course data declares prov 0.3.0. So the category does **not** tell a measured value from a supplier-declared one. Use the source and connector for that [I].

**Supersession.** Set B supersedes set A when B `prov:wasRevisionOf` A. A set is **current** if no set in your evidence set revises it [I: our working definition for this project].

## 4. Rules, derivation logging and premises

**The rules host.** It runs the course rule pack with Apache Jena forward rules (RETE), with no RDFS or OWL axioms, and **derivation logging on**. You send it the assertion sets to reason over, one named graph per set, and it reasons over their union. Nothing is stored after the call. **Every deduction is returned with its rule, its matched premises and the sets stating each input premise.**
- Each matched premise is marked as one of three kinds:
  - an input triple, with the sets that state it;
  - a deduced triple, which has its own derivation;
  - a request parameter (the thresholds).
- For each deduction, the host also lists the sets stating any of its input premises. It follows deduced premises down to input triples, over all of the deduction's derivations.

**The course rule pack** (a separate document) gives all four rule sets over the steel terms: trace, GWP per tonne, recycled-content threshold and low-carbon candidate. The host loads it unchanged and returns it on request.

**What the host does not check** [I]. It does not know your evidence set, or which sets are current. It reasons over whatever you send. Among the sets you sent, it lists every set that states a premise, current or not; it cannot see any other set. Whether a derivation is acceptable evidence for a claim is your level-3 check (§5).

**How the premises are obtained** [V: the method names are checked against the public Jena inference page and the `RuleDerivation` API documentation, 2026-12-07]. With derivation logging on (`setDerivationLogging(true)`), each deduced triple has derivations through `getDerivation(t)`. Each `RuleDerivation` gives the rule, the matched triples (`getMatches()`) and the conclusion. You need not do this yourself. It helps you read the host's output, and you may redo it in your own Jena host to cross-check the host [I].
- Check them again for the Jena version in your environment [R: Jena inference].

## 5. Three levels of checking

A **claim** is one atomic statement in an answer, with its citations. A citation names an assertion set and the triple (or value) it supports.

1. **Citation validity.** Every cited set is in the evidence set you were given, the cited triple is in that set, and the cited value matches exactly: same literal, same unit.
2. **Evidential support.** The cited items **alone** suffice for the claim. Check it with a SPARQL query or a rule run **over only the cited sets**. Citing the right sets is not enough if they don't decide the claim.
3. **Logical entailment.** A derived claim is, for example, "heat X meets the low-carbon criterion". Run the rules host over only the evidence sets, with the question's thresholds. For a derived claim you assert, the host must deduce it. Then check one of its reported derivations [I]:
   - every input premise of that derivation is stated in a set that is in the evidence set and is current (§3). "Every" is recursive: it covers the input premises of each deduced premise too;
   - each premise triple is in the set the host names, which you re-check yourself with a `GRAPH ?g` query (§2);
   - the parameter premises are the question's thresholds;
   - a rerun over only that derivation's premise sets gives the same conclusion.

   **Gathering one derivation's premise sets** [I]. Take the `sets` of its input premises. For each deduced premise, follow that premise's own entry in the host's `deductions`, choose one of its derivations, and repeat. Don't use the deduction's `premise_sets` for this: it spans all of the deduction's derivations, so it may hold more sets than one derivation needs.

   **A "no" is an answer** [I]. Some yes/no and list questions have a negative answer: "does heat X reach a recycled-content threshold?", or "which of these heats are candidates?". Suppose the inputs the rule needs are stated in current evidence sets, and the host deduces nothing for a heat. Then the answer is "no", or the heat is not listed. Cite the sets stating those inputs. This is not an abstention.

SIFRA's existing two-stage demo, which is not part of your environment, checks only level 1 and a rule verdict over everything visible. Your condition C1 and the rules-only reference (§9) rebuild that **baseline**; it is not your design [I].

## 6. Abstention

The system must say "I cannot answer" with a reason code when:
- **`INSUFFICIENT`:** no set in the evidence set supports an answer, or a required field is missing;
- **`CONFLICT`:** two current sets from different sources assert different values for the same subject and property, and neither revises the other;
- **`SUPERSEDED`:** the only support is a set that another set in the evidence set revises;
- **`UNVERIFIED`:** a derived claim you would assert has no reported derivation that passes your level-3 check (§5) [I].

**Which code for a derived claim** [I]. Use this when you cannot give a derived claim, or a "no" under §5. Look at the premises the claim needs:
- a needed premise is in no set of the evidence set: INSUFFICIENT;
- a needed premise is stated only in superseded sets: SUPERSEDED;
- two current evidence sets from different sources give the same subject and property of a needed premise different values, and neither revises the other: CONFLICT (as in the list above);
- every needed premise is present, with no conflict, but a derivation fails any other level-3 check: UNVERIFIED.

**SUPERSEDED or INSUFFICIENT for a field:** If some set in the evidence set states the field and every such set is revised by another set in the evidence set: SUPERSEDED. If no set states it: INSUFFICIENT.

These four codes are our proposal [I]; you may refine them, but keep them fixed before the evaluation runs.

## 7. The trace record

One record per answer, stored as JSON (or as PROV-shaped RDF). It holds:
- the question id and text;
- the evidence set: each set's IRI and its `sprov:payloadHash`;
- each claim, with its citations;
- **each verification step:** the level; the query text or the rule-set name and version; the premises as the host reported them (triples, rules and set IRIs), and the result of each of your checks on them [I]; the verdict;
- the final decision, answer or abstain, with the reason code;
- the per-call model record (§8).

**Record no chain of thought:** store inputs, outputs and checks, not the model's reasoning text.

**A record must replay:** re-running its recorded queries and rules over the recorded sets gives the same verdicts.

## 8. Per-call recording for a local model

Every model call is logged with:
- the model name, and the weights' hash or tag (for an API endpoint, if one is provided later: the model identifier it reports);
- the quantisation;
- the server software and version;
- temperature (0) and seed;
- the prompt-template hash;
- the JSON schema or grammar used for structured output;
- input and output hashes, and the raw output;
- the time.

Choose a local server that offers schema- or grammar-constrained decoding, and use it, so citations always parse [I].

Fix one model and quantisation for the main runs. **Name it in the report, and don't generalise beyond it.**

## 9. Conditions and measures

**Conditions** (about 80 questions; each condition run 3 times):
- **C0:** the LLM with the evidence in context, no checks;
- **C1:** C0 plus citation checks;
- **C2:** C1 plus support queries;
- **C3:** C2 plus rule entailment (your checks of the host's reported premises, §5) and abstention.
- A rules-only reference answers the rule-derivable questions.

**Question classes:**
- 30 answerable by lookup;
- 20 needing a rule derivation;
- 15 with insufficient evidence;
- 15 with conflicting or superseded evidence.

**Measures:**
- citation validity rate;
- supported-claim precision against gold;
- entailment-verified rate: of the derived claims you assert, the share with a reported derivation that passes your level-3 check [I]. A "no" under §5 is not counted here; it is scored against gold like any other answer;
- unsupported claims per answer;
- abstention precision and recall (on the 15 + 15);
- conflict detection rate;
- trace completeness (the share of records that replay);
- latency per answer.

**Planted test cases:**
- a fabricated citation;
- a changed value in a citation;
- a correct citation with a wrong conclusion;
- a superseded set cited;
- two sources disagreeing.

**Acceptance:**
- all four conditions run on all questions;
- at least 95 % of trace records replay;
- every reported number can be regenerated from the logs.

## 10. Reading list (public standards only)

Each is cited by name and URL. On 2026-12-07 every URL was checked to open the page named. Only the Jena pages were checked for content: the method names used in §4.

| Standard | URL | Checked |
|---|---|---|
| RDF 1.1 Concepts and Abstract Syntax (W3C Recommendation) | https://www.w3.org/TR/rdf11-concepts/ | URL |
| RDF 1.1 TriG (W3C Recommendation) | https://www.w3.org/TR/trig/ | URL |
| SPARQL 1.1 Query Language (W3C Recommendation), the sections on RDF datasets and `GRAPH` | https://www.w3.org/TR/sparql11-query/ | URL |
| PROV-O: The PROV Ontology (W3C Recommendation) | https://www.w3.org/TR/prov-o/ | URL |
| Apache Jena: Reasoners and rule engines (inference documentation) | https://jena.apache.org/documentation/inference/ | URL and the names `setDerivationLogging`, `getDerivation`, `RuleDerivation` |
| Apache Jena: Fuseki | https://jena.apache.org/documentation/fuseki2/ | URL |
