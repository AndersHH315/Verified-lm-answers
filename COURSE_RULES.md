# Course rule pack: Jena forward rules over the steel-passport terms

**Marks:**
- **[I]** is a design choice or inference of ours.
- Unmarked statements about SIFRA's reasoner and the data describe SIFRA's implementation and the model's vocabulary as supplied in your environment. Unmarked statements about the course rules host describe the host you get.

**Change note, v04:** §2 now describes the course rules host you get, which runs this pack and reports premises. A Jena host of your own is optional, for cross-checks. The builtin semantics stay as reference. In §3, one comment line is aligned with the rule file; the rules themselves are unchanged. §4 is unchanged.

## 1. Why a course pack

SIFRA's rule reasoner has four built-in rule sets that work on a demo data shape:
- the recycled-content rules read a demo-only plain number;
- the per-tonne rule writes a demo-only output term.

The course data states recycled content as `dst:recycledContent`, an `env:Quantity` with `env:amount` and `env:unit unit:PERCENT`. The rules below keep each rule set's intent and arithmetic, and read the course terms instead.

**Output terms** use a course namespace `crs: <https://example.org/course#>`. They are deductions, not source data [I].

## 2. The course rules host

SIFRA's rule reasoner runs only its own built-in rule sets, so you get a **course rules host** that runs this pack. It does four things:
1. **It loads the pack at start,** against a private builtin registry that holds only Jena's `notEqual` and the four exact builtins below. It refuses a rule that calls any other builtin, and a pack that contains `@include`.
2. **It runs a `GenericRuleReasoner`** in forward (RETE) mode, with **derivation logging on** and no RDFS or OWL.
3. **It adds the request parameters** as triples on `crs:request`, after **dropping any input triple that uses a parameter predicate**, so the data can't set its own threshold. SIFRA's reasoner does the same.
4. **It returns every deduction** with its rule, its matched premises and the sets stating each input premise. The Project 1 onboarding note (§4) says how to read that output.

You send the host data and the two thresholds. It takes no rules from you.

**A host of your own is optional** [I]. You may write a small Jena host of your own to cross-check the supplied one. If you do, follow points 1–3 above, and the builtin semantics below.

**The exact builtins.** The supplied host implements them to these semantics; a host of your own needs equivalents:
- Only seven datatypes count as numbers: `xsd:decimal`, `xsd:integer`, `xsd:int`, `xsd:long`, `xsd:short`, `xsd:nonNegativeInteger` and `xsd:positiveInteger`. Anything else makes the clause fail, and no inference is made.
- Arithmetic is decimal (for example Java's BigDecimal) with 16 significant digits, rounding half-even.
- Results are `xsd:decimal` in plain notation, with trailing zeros removed (1.85 × 1000 gives `1850`).
- `exactQuotient(a, b, ?c)`: c = a / b; fails if b is 0;
- `exactProduct(a, b, ?c)`: c = a × b;
- `exactGe(a, b)`: a ≥ b;
- `exactLe(a, b)`: a ≤ b.

**Why not Jena's own `quotient`:** it takes the long value of any non-float number, so 1850 / 1000 gives 1 and 0.56 / 1 gives 0.

## 3. The rules

```
@prefix core: <https://w3id.org/sifra/model/core#>.
@prefix sid:  <https://w3id.org/sifra/model/id#>.
@prefix env:  <https://w3id.org/sifra/model/env#>.
@prefix dst:  <https://example.org/vocab/demo-steel#>.
@prefix unit: <http://qudt.org/vocab/unit/>.
@prefix crs:  <https://example.org/course#>.

# ---- course-trace: same intent and form as the SIFRA "trace" set; only the output namespace changes ----
[c-trace-1: (?a sid:sameEntityAs ?b) -> (?b sid:sameEntityAs ?a)]
[c-trace-2: (?a sid:sameEntityAs ?b), (?b sid:sameEntityAs ?c), notEqual(?a, ?c) -> (?a sid:sameEntityAs ?c)]
[c-trace-3: (?d env:declaredFor ?x), (?x sid:sameEntityAs ?y) -> (?d env:declaredFor ?y)]
[c-trace-4: (?d env:declaredFor ?p), (?b rdf:type core:Batch), (?b core:instanceOf ?p) -> (?d crs:declarationAppliesTo ?b)]
[c-trace-5: (?i core:ofBatch ?b), (?d crs:declarationAppliesTo ?b) -> (?d crs:declarationAppliesTo ?i)]

# ---- course-gwp-per-tonne: GWP-total, module A1-A3, kg CO2-eq per tonne of product ----
# Declared unit kg: (v / a) x 1000.  Declared unit t: v / a.  Any other declared unit, a result unit
# other than kg, another indicator or another module: no inference.
[c-gwp-1: (?d env:declaredUnit ?q), (?q env:unit unit:KiloGM), (?q env:amount ?a),
          (?d env:result ?r), (?r env:indicator env:indicator-GWP-total), (?r env:module env:module-A1-A3),
          (?r env:unit unit:KiloGM), (?r env:amount ?v),
          exactQuotient(?v, ?a, ?k), exactProduct(?k, '1000'^^xsd:decimal, ?t)
          -> (?d crs:gwpTotalA1A3KgPerTonne ?t)]
[c-gwp-2: (?d env:declaredUnit ?q), (?q env:unit unit:TONNE), (?q env:amount ?a),
          (?d env:result ?r), (?r env:indicator env:indicator-GWP-total), (?r env:module env:module-A1-A3),
          (?r env:unit unit:KiloGM), (?r env:amount ?v),
          exactQuotient(?v, ?a, ?t)
          -> (?d crs:gwpTotalA1A3KgPerTonne ?t)]

# ---- course-recycled-threshold: parameter (crs:request crs:minRecycledContentPct ?min) ----
[c-recycled-1: (?b dst:recycledContent ?q), (?q env:unit unit:PERCENT), (?q env:amount ?s),
               (crs:request crs:minRecycledContentPct ?min), exactGe(?s, ?min)
               -> (?b crs:meetsRecycledContentPct ?min)]

# ---- course-low-carbon-candidate: parameters min recycled content and max GWP per tonne ----
[c-lowcarbon-1: (?b rdf:type core:Batch), (?b core:instanceOf ?p),
        (?b dst:recycledContent ?rq), (?rq env:unit unit:PERCENT), (?rq env:amount ?s),
        (crs:request crs:minRecycledContentPct ?min), exactGe(?s, ?min),
        (?d env:declaredFor ?p), (?d env:declaredUnit ?q), (?q env:unit unit:KiloGM), (?q env:amount ?a),
        (?d env:result ?r), (?r env:indicator env:indicator-GWP-total), (?r env:module env:module-A1-A3),
        (?r env:unit unit:KiloGM), (?r env:amount ?v),
        exactQuotient(?v, ?a, ?k), exactProduct(?k, '1000'^^xsd:decimal, ?t),
        (crs:request crs:maxGwpKgPerTonne ?max), exactLe(?t, ?max)
        -> (?b crs:lowCarbonCandidate ?d)]
[c-lowcarbon-2: (?b rdf:type core:Batch), (?b core:instanceOf ?p),
        (?b dst:recycledContent ?rq), (?rq env:unit unit:PERCENT), (?rq env:amount ?s),
        (crs:request crs:minRecycledContentPct ?min), exactGe(?s, ?min),
        (?d env:declaredFor ?p), (?d env:declaredUnit ?q), (?q env:unit unit:TONNE), (?q env:amount ?a),
        (?d env:result ?r), (?r env:indicator env:indicator-GWP-total), (?r env:module env:module-A1-A3),
        (?r env:unit unit:KiloGM), (?r env:amount ?v),
        exactQuotient(?v, ?a, ?t),
        (crs:request crs:maxGwpKgPerTonne ?max), exactLe(?t, ?max)
        -> (?b crs:lowCarbonCandidate ?d)]
```

**Differences from SIFRA's built-in rule sets:**
- recycled content is read through `env:Quantity`, **with the unit checked** (`unit:PERCENT`);
- the output and parameter terms are in `crs:`;
- the logic and arithmetic are otherwise the same.

SIFRA's rule sets carry each rule's N3 form in a comment, for cross-checking with another reasoner; these course rules don't [I: add them if you take the N3 cross-check as a stretch goal].

**Relation to the generator's derived sets [I]:** a derived set states the per-tonne value as a `dst:CarbonFootprint` with `dst:ghgEmissions` = the `crs:gwpTotalA1A3KgPerTonne` value in `unit:KiloGM`, and `dst:referenceMass` 1.0 `unit:TONNE`. The generator computes it with the same exact arithmetic, so the two agree.

## 4. Expected results on a small example (hand-computed)

**Input:**

| Item | Facts |
|---|---|
| Grade GR1 | `<https://example.org/01/09900003000018> a core:ProductType` |
| Grade GR2 | `<https://example.org/01/09900003000025> a core:ProductType` |
| Declaration DEC1 | `env:declaredFor` GR1; declared unit 1.0 `unit:TONNE`; GWP-total A1–A3 `1720.0` `unit:KiloGM` |
| Declaration DEC2 | `env:declaredFor` GR2; declared unit 1000 `unit:KiloGM`; GWP-total A1–A3 `1850.0` `unit:KiloGM` |
| Declaration DEC3 | `env:declaredFor` GR2; declared unit 1.0 `unit:TONNE`; **GWP-fossil only**, A1 `1500.0` `unit:KiloGM` |
| Heat H1 | `a core:Batch`; `core:instanceOf` GR1; recycled content 34.6 % |
| Heat H2 | `a core:Batch`; `core:instanceOf` GR1; recycled content 72.0 % |
| Heat H3 | `a core:Batch`; `core:instanceOf` GR2; recycled content 81.5 % |
| Heat H4 | `a core:Batch`; `core:instanceOf` GR2; recycled content 55.0 % in set A, **and 49.0 % in set B (a planted conflict)** |
| Heat H5 | `a core:Batch`; `core:instanceOf` GR1; **no recycled content (a planted missing field)** |

**Request parameters:** `crs:minRecycledContentPct "50"^^xsd:decimal`, `crs:maxGwpKgPerTonne "1800"^^xsd:decimal`.

**Expected deductions** (hand-computed; your run must reproduce them):

| Rule set | Deduction | Rule | Working |
|---|---|---|---|
| course-gwp-per-tonne | DEC1 `crs:gwpTotalA1A3KgPerTonne "1720"^^xsd:decimal` | c-gwp-2 | 1720.0 / 1.0 = 1720 |
| course-gwp-per-tonne | DEC2 `crs:gwpTotalA1A3KgPerTonne "1850"^^xsd:decimal` | c-gwp-1 | 1850.0 / 1000 = 1.85; × 1000 = 1850 |
| course-gwp-per-tonne | none for DEC3 | — | not GWP-total, and not module A1–A3 |
| course-trace | DEC1 `crs:declarationAppliesTo` H1, H2, H5 | c-trace-4 | grade GR1 |
| course-trace | DEC2 and DEC3 `crs:declarationAppliesTo` H3, H4 | c-trace-4 | grade GR2 |
| course-recycled-threshold | H2, H3 and H4 `crs:meetsRecycledContentPct "50"^^xsd:decimal` | c-recycled-1 | 72.0, 81.5 and 55.0 ≥ 50. H1 (34.6) no; H5 has no value |
| course-low-carbon-candidate | H2 `crs:lowCarbonCandidate` DEC1 | c-lowcarbon-2 | 72.0 ≥ 50 and 1720 ≤ 1800 |
| course-low-carbon-candidate | none for H3 and H4 | — | GR2's per-tonne value is 1850 > 1800; DEC3 has no GWP-total A1–A3 |
| course-low-carbon-candidate | none for H1 and H5 | — | H1: 34.6 < 50; H5: no recycled content |

**The lesson in H4 [I]:** over the union of sets A and B, `c-recycled-1` derives H4 meets 50 from set A's 55.0 alone. The rules don't see the conflict. **Your verifier must:**
1. map the derivation's premises back to their sets;
2. notice that set B gives a different value for the same heat and property;
3. abstain with `CONFLICT`, not report the deduction as entailed.
