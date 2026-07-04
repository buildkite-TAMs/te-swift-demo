# Test Engine Lab: XCTest (Swift)

A hands-on lab that takes a plain Swift Package Manager + **XCTest** suite and
wires it into **Buildkite Test Engine** using the official
[`test-collector-swift`](https://github.com/buildkite/test-collector-swift)
package. By the end you'll have real test analytics — timings, pass/fail history,
and flaky-test detection — flowing into a Test Engine suite.

**Time:** ~15 minutes · **Level:** beginner · **Agent:** a **macOS** agent with Xcode

> ⚠️ **macOS AGENT REQUIRED — this lab cannot run on the default `aws` queue.**
> XCTest and `swift test` need the Swift/Xcode toolchain, which only runs on
> **macOS**. The tam-sandbox default `aws` queue is **Linux** and will fail this
> build. There is also no Docker plugin here — macOS/Xcode isn't containerized.
> You must point the step at a **macOS queue** whose agents have Xcode installed.
> The `agents: { queue: "macos" }` in `.buildkite/pipeline.yml` is a placeholder;
> repoint it at a real macOS queue before running.

---

## What's in this repo

```
te-swift-demo/
├── Package.swift                          # ← adds the test-collector-swift dependency
├── Sources/Calculator/Calculator.swift    # trivial code under test
├── Tests/CalculatorTests/
│   ├── CalculatorTests.swift              # 6 passing tests + the collector import
│   └── FlakyLabTests.swift               # opt-in flaky test for the stretch lab
└── .buildkite/pipeline.yml                # runs `swift test` on a macOS agent, reports to Test Engine
```

The only things that connect XCTest to Test Engine are:

1. the package dependency in `Package.swift` (adding `BuildkiteTestCollector`
   to the test target), and
2. a single import at the top of the test file:

   ```swift
   import BuildkiteTestCollector
   ```

Importing the collector links its `XCTestObservation` observer into the test
bundle, which then uploads results automatically. Everything else is a normal
Swift project.

---

## Lab steps

### 1. Create a Test Engine suite and grab its token

1. In Buildkite, go to **Test Engine → New suite**.
2. Name it `swift-demo`, choose **Swift / XCTest** as the framework.
3. Copy the **API token** it shows you (this is your `BUILDKITE_ANALYTICS_TOKEN`).

### 2. Make the token available to the pipeline (as a Buildkite secret)

This repo uses **Buildkite secrets** — the token is stored encrypted in the
cluster and pulled at job start, never committed and never a plain env var.

1. Create a cluster secret holding the suite token. Its key **cannot** start with
   `BUILDKITE`/`BK`, so we call it `SWIFT_ANALYTICS_TOKEN`:

   ```bash
   curl -H "Authorization: Bearer $TOKEN" \
     -X POST "https://api.buildkite.com/v2/organizations/tam-sandbox/clusters/<CLUSTER_ID>/secrets" \
     -H "Content-Type: application/json" \
     -d '{
       "key": "SWIFT_ANALYTICS_TOKEN",
       "value": "<the suite api_token from step 1>",
       "policy": "- pipeline_slug: te-swift-demo"
     }'
   ```
   (Or create it in the UI: **Cluster → Secrets → New secret**.)

2. The pipeline declares `secrets: [SWIFT_ANALYTICS_TOKEN]`, which injects it as a
   job env var. Because the collector specifically wants `BUILDKITE_ANALYTICS_TOKEN`,
   the step re-exports it:

   ```yaml
   command: 'export BUILDKITE_ANALYTICS_TOKEN="$$SWIFT_ANALYTICS_TOKEN" && swift test'
   secrets:
     - SWIFT_ANALYTICS_TOKEN
   ```

   The `policy` scopes the secret to this pipeline only, and Buildkite redacts the
   value from build logs automatically.

   > ⚠️ **Gotcha — use `$$`, not `$`.** `buildkite-agent pipeline upload`
   > interpolates `$VARIABLE` at **upload time**, which is *before* the secret is
   > injected at runtime — so `$SWIFT_ANALYTICS_TOKEN` would expand to an empty
   > string and silently upload nothing. Escaping as `$$SWIFT_ANALYTICS_TOKEN`
   > passes a literal `$` through, so the shell expands it at **runtime** on the
   > agent where the secret exists. (Alternatively, put the command in a committed
   > script file — script contents aren't interpolated at upload time.)

   > **Xcode note (if you run via Xcode instead of `swift test`):** Xcode doesn't
   > pass environment variables to the test runner automatically. In your test
   > scheme / test plan, add `BUILDKITE_ANALYTICS_TOKEN: $(BUILDKITE_ANALYTICS_TOKEN)`
   > under **Environment Variables**. This lab uses `swift test` from the command
   > line, so the `export` above is sufficient.

### 3. Push this repo and create the pipeline

```sh
# from inside te-swift-demo/
git init && git add . && git commit -m "XCTest + Test Engine demo"
git remote add origin git@github.com:buildkite-TAMs/te-swift-demo.git
git push -u origin main
```

Create a pipeline pointing at the repo (the `.buildkite/pipeline.yml` is picked
up automatically). **Make sure the pipeline's step targets a macOS queue with
Xcode** — see the warning at the top of this README.

### 4. Run a build

Trigger a build on `main`. Watch the `:swift: XCTest → Test Engine` step:

```
Compiling Calculator...
Test Suite 'CalculatorTests' started
Test Case '-[CalculatorTests testAdd]' passed
...
Test Suite 'All tests' passed
Executed 6 tests, with 0 failures
```

### ✅ Checkpoint

- The build is **green** (6 tests, 0 failures — the flaky test is skipped).
- In **Test Engine → swift-demo** you see a **run** for this build, with all 6
  tests, their durations, and the branch/commit/build attached.

If the run appears but has no branch/commit, the CI env isn't reaching the
collector — check [CI environments](https://buildkite.com/docs/test-engine/test-collection/ci-environments)
and confirm the agent exports the `BUILDKITE_*` build variables to `swift test`.

---

## Stretch lab: flaky-test detection

Test Engine spots tests that pass and fail without code changes. Let's create one.

1. Turn on the flaky test by setting an env var on the pipeline (or the build):

   ```
   RUN_FLAKY_LAB=true
   ```

   `Tests/CalculatorTests/FlakyLabTests.swift` uses `XCTSkipUnless` so it's
   **skipped by default** and only runs when `RUN_FLAKY_LAB` is set — then it
   fails ~30% of the time on purpose.

2. Trigger the build **6–10 times** on `main` (Buildkite → **New Build**, or use
   a scheduled build). Some pass, some fail.

3. Open **Test Engine → swift-demo → Flaky tests**. After a few mixed runs the
   `testSometimesPassesSometimesFails` test is flagged **flaky**, with its
   reliability percentage and run history.

### 🎯 Stretch challenge

Split results by team or suite. Group related tests into their own `XCTestCase`
subclasses / test targets and confirm you can filter by them in Test Engine, or
explore [execution tags](https://buildkite.com/docs/test-engine/test-collection)
for your collector version. Re-run and confirm the breakdown appears.

---

## What you learned

- Test Engine collection for Swift is **one package dependency + one `import`** —
  no rewrite of tests. The `import BuildkiteTestCollector` is the hook.
- Results are attributed to a build via the **Buildkite CI environment**, which
  is why the agent must export the `BUILDKITE_*` variables to `swift test`.
- Flaky detection needs **multiple runs** of the same test to build history.

**Talking point for customers:** the collector is additive and low-risk — it
attaches as an `XCTestObservation` observer, so a token misconfiguration degrades
gracefully (tests still run, results just don't upload) rather than breaking the
build.
