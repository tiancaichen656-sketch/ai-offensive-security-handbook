# Ai Assisted Fuzzing And Vulnerability Discovery

# AI-Assisted Fuzzing & Automated Vulnerability Discovery

## Overview

Large-language models (LLMs) can super-charge traditional vulnerability-research pipelines by generating semantically rich inputs, evolving grammars, reasoning over crash data, and even proposing multi-bug patches. This page collects the most effective patterns observed during DARPA鈥檚 AI Cyber Challenge (AIxCC) finals and other public research.[4][5]

What follows is not a description of one specific competition system, but an abstraction of the techniques so you can reproduce them in your own workflows.

## 1. LLM-Generated Seed Inputs

Traditional coverage鈥揼uided fuzzers (AFL++, libFuzzer, Honggfuzz鈥? start with a small corpus of seeds and mutate bytes blindly. When the target input format is complex (SQL, URLs, custom binary protocols) random mutations usually break the syntax before interesting branches are reached.

LLMs can solve this bootstrap problem by emitting *seed generators* 鈥?short scripts that output **syntax-correct but security-relevant inputs**. For example:

```prompt
SYSTEM: You are a helpful security engineer.
USER:
Write a Python3 program that prints 200 unique SQL injection strings targeting common anti-pattern mistakes (missing quotes, numeric context, stacked queries).  Ensure length 鈮?256 bytes / string so they survive common length limits.
```

```python
# gen_sqli_seeds.py (truncated)
PAYLOADS = [
    "1 OR 1=1 -- ",
    "' UNION SELECT NULL,NULL--",
    "0; DROP TABLE users;--",
    ...
]
for p in PAYLOADS:
    print(p)
```

Run once and feed the output directly into the fuzzer鈥檚 initial corpus:

```bash
python3 gen_sqli_seeds.py > seeds.txt
afl-fuzz -i seeds.txt -o findings/ -- ./target @@
```

Benefits:

1. Semantic validity 鈫?deeper coverage early.
2. Re-generatable: tweak the prompt to focus on XSS, path traversal, binary blobs, etc.
3. Cheap (< 1 垄 with GPT-3.5).

### Tips

- Instruct the model to *diversify* payload length and encoding (UTF-8, URL-encoded, UTF-16-LE) to bypass superficial filters.
- Ask for a *single self-contained script* 鈥?avoids JSON formatting hiccups.

## 2. Grammar-Evolution Fuzzing

A more powerful variant is to let the LLM **evolve a grammar** instead of concrete seeds. The workflow (鈥淕rammar Guy鈥?pattern) is:

1. Generate an initial ANTLR/Peach/LibFuzzer grammar via prompt.
2. Fuzz for N minutes and collect coverage metrics (edges / blocks hit).
3. Summarise uncovered program areas and feed the summary back into the model: `The previous grammar triggered 12 % of the program edges. Functions not reached: parse_auth, handle_upload. Add / modify rules to cover these.`
4. Merge the new rules, re-fuzz, repeat.

Pseudo-code skeleton:

```python
for epoch in range(MAX_EPOCHS):
    grammar = llm.refine(grammar, feedback=coverage_stats)
    save(grammar, f"grammar_{epoch}.txt")
    coverage_stats = run_fuzzer(grammar)
```

Key points:

- Keep a *budget* 鈥?each refinement uses tokens.
- Use `diff` + `patch` instructions so the model edits rather than rewrites.
- Stop when 螖coverage < 蔚.

## 3. Local-LLM libFuzzer Harness Engineering

For source that cannot leave an analyst workstation, a local code model can draft the small adapter between fuzzer bytes and a C/C++ API. The useful security boundary is explicit: **the model writes and revises test infrastructure; coverage-guided mutation explores inputs; sanitizers report invalid operations; a human reviews the harness and triages findings**.[9]

For engine-level corpus, feedback, snapshot, and stateful-fuzzing techniques that do not depend on an LLM, see the general [Fuzzing Methodology](../generic-methodologies-and-resources/fuzzing.html).

Start with the exact declaration copied from the target header and constrain the output format. A narrow prompt reduces invented APIs and makes the result easy to review:[8][9]

```prompt
Write a libFuzzer target for this exact declaration:
int parse_records(const uint8_t *data, size_t size);

Output only C code. Implement LLVMFuzzerTestOneInput, include the
declaration, pass data and size unchanged, and do not use files,
network access, randomness, clocks, threads, or persistent state.
```

For a raw byte parser, the expected result should be no more complicated than:[6][9]

```c
#include <stddef.h>
#include <stdint.h>

extern int parse_records(const uint8_t *, size_t);

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    (void)parse_records(data, size);
    return 0;
}
```

Compilation is only the first validation gate. Review every generated target against these invariants before spending CPU time on it:[6][8][9]

- **Exact API:** compare types, ownership rules, initialization, teardown, and calling convention with the real header and existing callers.
- **Harness safety:** guard every read from `data`; sanitizer findings must originate in the target, not generated glue.
- **Repeatability:** make the result a function of `data` and `size`; remove external I/O, time, uncontrolled randomness, unjoined threads, and state that survives between calls.
- **Throughput:** initialize expensive immutable state once only when this cannot affect behavior, bound input size, suppress logging, and free per-input allocations.
- **Reachability:** verify that the intended functions and branches execute. A target that compiles but only exercises rejection paths is a silent failure.

### Structure-aware targets: preserve invariants without hiding bugs

If most raw inputs fail a magic, length, version, or checksum gate, use the fuzz bytes as **typed field material** and rebuild a valid object. Fix format constants, leave semantic fields and payload bytes mutable, and derive integrity metadata from the reconstructed payload. `FuzzedDataProvider` is useful for consuming bounded typed values, while the adapter remains responsible for limiting any generated allocation and conversion.[9]

Example structure-aware C++ target `#include <fuzzer/FuzzedDataProvider.h> #include <stddef.h> #include <stdint.h> #include <vector> extern "C" int parse_message(const uint8_t *, size_t); extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) { FuzzedDataProvider fdp(data, size); uint8_t version = fdp.ConsumeIntegral<uint8_t>(); auto body = fdp.ConsumeRemainingBytes<uint8_t>(); if (body.size() > UINT16_MAX) body.resize(UINT16_MAX); uint16_t len = static_cast<uint16_t>(body.size()); std::vector<uint8_t> msg = {0x8b, 'M', 'S', 'G', version, static_cast<uint8_t>(len >> 8), static_cast<uint8_t>(len)}; msg.insert(msg.end(), body.begin(), body.end()); (void)parse_message(msg.data(), msg.size()); return 0; }`

Do not use one structure-repairing target for every question. Maintain one target that derives lengths/checksums to explore deep valid states, and another that keeps the **declared** metadata fuzzer-controlled while bounding only the harness鈥?own reads and allocations. The second target preserves mismatched-length and bad-integrity attack surfaces that automatic repair would otherwise erase.[9]

### Seeds, dictionaries, sanitizers, and coverage feedback

Ask the model to generate a script that writes binary seeds rather than asking it to print binary directly. Seed empty, minimal, typical, and boundary-valid objects; then extract magic values, tags, enum encodings, and parser keywords into a reviewed dictionary. libFuzzer accepts that dictionary with `-dict=`, and keeps mutations that expose new coverage in the corpus.[6][9]

```text
magic="\x8bMSG"
version_min="\x00"
version_max="\xff"
config_tag="CONFIG"
```

Build the same target with complementary instrumentation. ASan and UBSan can share a fuzzing binary; use a separate MSan build and instrument its dependencies to avoid reports caused by uninstrumented code.[6][9]

```bash
clang++ -g -O1 -fsanitize=fuzzer,address,undefined \
  -fno-sanitize-recover=undefined target.cc harness.cc -o fuzz_target
./fuzz_target corpus -dict=msg.dict -max_len=65535

clang++ -g -O1 -fsanitize=fuzzer,memory \
  target.cc harness.cc -o fuzz_target_msan
```

Treat coverage as the evaluator for each model revision. In libFuzzer output, early-flat `cov`/`ft` and a static corpus usually mean bad framing, an overly restrictive early return, or the wrong call; low `exec/s` points to expensive setup, I/O, allocation, or leaked state. `NEW` only proves that a coverage feature changed, not that the intended parser was reached.[6][9]

For source-level feedback, make a coverage build, fuzz it, and give the model only the uncovered functions plus their guarding conditions. Verify the resulting harness/seed/dictionary diff and measure again:[7][8][9]

```bash
clang++ -g -O1 -fsanitize=fuzzer \
  -fprofile-instr-generate -fcoverage-mapping target.cc harness.cc -o fuzz_cov
mkdir -p profiles
LLVM_PROFILE_FILE='profiles/%p.profraw' ./fuzz_cov -max_total_time=300 corpus
llvm-profdata merge -sparse profiles/*.profraw -o fuzz.profdata
llvm-cov report ./fuzz_cov -instr-profile=fuzz.profdata
llvm-cov show ./fuzz_cov -instr-profile=fuzz.profdata \
  --show-branches=count --region-coverage-lt=1 target.cc
```

The scalable loop is therefore **generate 鈫?compile/link 鈫?smoke-test under sanitizers 鈫?measure target coverage 鈫?provide the smallest relevant coverage/source context 鈫?revise 鈫?re-measure**. OSS-Fuzz-Gen applies the same principle by evaluating generated targets for compilability, runtime failures, coverage, and coverage improvement over existing targets instead of accepting plausible code at face value.[7][8]

3. Agent-Based PoV (Exploit) Generation

## 4. Agent-Based PoV (Exploit) Generation

After a crash is found you still need a **proof-of-vulnerability (PoV)** that deterministically triggers it.

A scalable approach is to spawn many lightweight workers (processes, threads, or containers), each using a different model or sampling configuration. The AIxCC finalist survey gives concrete scale examples: one team used **thousands of concurrent agents** for AI-first PoV generation, while another orchestrated **300鈥?00 fuzzing agents** and reserved LLMs for higher-level semantic reasoning.[4]

Pipeline:

1. Static/ dynamic analysis produces *bug candidates* (struct with crash PC, input slice, sanitizer msg).
2. Orchestrator distributes candidates to agents.
3. Agent reasoning steps: a. Reproduce bug locally with `gdb` + input. b. Suggest minimal exploit payload. c. Validate exploit in sandbox. If success 鈫?submit.
4. Failed attempts are **re-queued as new seeds** for coverage fuzzing (feedback loop).

Advantages:

- Parallelisation hides single-agent unreliability.
- Auto-tuning of temp / model size based on observed success-rate.

4. Directed Fuzzing with Fine-Tuned Code Models

## 5. Directed Fuzzing with Fine-Tuned Code Models

Fine-tune an open-weight model (e.g. Llama-7B) on C/C++ source labelled with vulnerability patterns (integer overflow, buffer copy, format string). Then:

1. Run static analysis to get function list + AST.
2. Prompt model: *鈥淕ive mutation dictionary entries that are likely to break memory safety in function X鈥?/em>.*
3. Insert those tokens into a custom `AFL_CUSTOM_MUTATOR`.

Example output for a `sprintf` wrapper:

```
{"pattern":"%99999999s"}
{"pattern":"AAAAAAAA....<1024>....%n"}
```

Empirically this shrinks time-to-crash by >2脳 on real targets.

5. AI-Guided Patching Strategies

## 6. AI-Guided Patching Strategies

5.1 Super Patches

### 6.1 Super Patches

Ask the model to *cluster* crash signatures and propose a **single patch** that removes the common root cause. Submit once, fix several bugs 鈫?fewer accuracy penalties in environments where each wrong patch costs points.

Prompt outline:

```
Here are 10 stack traces + file snippets.  Identify the shared mistake and generate a unified diff fixing all occurrences.
```

[Fuzzing Methodology](../generic-methodologies-and-resources/fuzzing.html)

5.2 Speculative Patch Ratio

### 6.2 Speculative Patch Ratio

Implement a queue where confirmed PoV-validated patches and *speculative* patches (no PoV) are interleaved at a 1:鈥婲 ratio tuned to scoring rules (e.g. 2 speculative : 1 confirmed). A cost model monitors penalties vs. points and self-adjusts N.

For deterministic file-by-file source review, mobile entry-point taskflows, kernel pattern audits, and evidence-gated vulnerability validation, see [AI-assisted source review and vulnerability validation](AI-Assisted-Source-Review-and-Vulnerability-Validation.html).

## Debugger-assisted crash triage

Mona v3 workflows for crash triage, function analysis, and controlled heap-chunk reachability are in [Exploiting Tools](../binary-exploitation/basic-stack-binary-exploitation-methodology/tools/#mona-v3-debugger-context-requests-for-crash-triage).

## Putting It All Together

An end-to-end CRS (Cyber Reasoning System) may wire the components like this:

```mermaid
graph TD
    subgraph Discovery
        A[LLM Seed/Grammar Gen] --> B[Fuzzer]
        C[Fine-Tuned Model Dicts] --> B
    end
    B --> D[Crash DB]
    D --> E[Agent PoV Gen]
    E -->|valid PoV| PatchQueue
    D -->|cluster| F[LLM Super-Patch]
    PatchQueue --> G[Patch Submitter]
```

## References

- [4] [Trail of Bits 鈥?AIxCC finals: Tale of the tape](https://blog.trailofbits.com/2025/08/07/aixcc-finals-tale-of-the-tape/)
- [5] [CTF Radiooo AIxCC finalist interviews](https://www.youtube.com/@ctfradiooo)
- [6] [LLVM 鈥?libFuzzer: a library for coverage-guided fuzz testing](https://llvm.org/docs/LibFuzzer.html)
- [7] [Google 鈥?OSS-Fuzz-Gen](https://github.com/google/oss-fuzz-gen)
- [8] [Google Online Security Blog 鈥?Leveling Up Fuzzing: Finding More Vulnerabilities with AI](https://security.googleblog.com/2024/11/leveling-up-fuzzing-finding-more.html)
- [9] [8kSec 鈥?AI-Assisted Fuzzing Harness Generation with a Local LLM](https://8ksec.io/ai-assisted-fuzzing-harness-local-llm)
