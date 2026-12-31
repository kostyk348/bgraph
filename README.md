<p align="center"><img src="docs/icon.svg" width="88" height="88" alt="bgraph icon"></p>

<p align="center"><img src="docs/banner.svg" alt="bgraph" width="100%"></p>

<p align="center"><img src="docs/badge-blood.svg" alt="Blood 0.0.28"> <img src="docs/badge-version.svg" alt="version 0.1.0"> <img src="docs/badge-license.svg" alt="MIT"> <img src="docs/badge-deps.svg" alt="std only"> <img src="docs/badge-tests.svg" alt="tests green"></p>

# bgraph

**Call graph of Blood source files: scans `fn` definitions and call sites, renders Mermaid, Graphviz DOT, JSON or a standalone HTML page with an inline SVG graph — zero dependencies.**

`bgraph` is a single native binary (Blood 0.0.28, `std` only). Point it at a `.blood` file or a directory (walked recursively, skipping `target/`, `.git/`, `.blood/`, `docs/`) and it lists every function and who calls whom.

## Demo

<p align="center"><img src="docs/demo.svg" alt="bgraph terminal demo" width="100%"></p>

<p align="center"><img src="docs/flow.svg" alt="bgraph pipeline" width="100%"></p>

## Build and run

```sh
blood check .
blood test
blood build bgraph.main -o target/bgraph

bgraph PATH... [--format mermaid|dot|json|html] [-o FILE]
bgraph help | --version
```

### Real output

```sh
$ bgraph ~/.hermes/profiles/forgessa/workspace/repos/agent-sidecar | head -8
graph TD
  n0["decode_args"]
  n1["eval_result_text"]
  n2["extract_call"]
  n3["fail_msg"]
  ...
  n120 --> n118

$ bgraph repos/agent-sidecar --format json | head -c 200
{"nodes":["block_check_render","build_validate_report",...],"edges":[{"from":"tool_web_markdown","to":"decode_args"},...]}

$ bgraph repos/agent-sidecar --format html -o graph.html
wrote graph.html (61234 bytes, 121 nodes, 140 edges)
```

The HTML page is self-contained: dark graphite palette, functions on a circle (16-point unit-circle table), call edges as lines, plus an edge table.

## How it works

```
bgraph (one binary, std only)
  ├─ walk()        directories recursively (skips target/.git/.blood/docs), *.blood files
  ├─ def_name()    `fn name(`, `pub fn`, `priv fn`, `fn Foo.bar(` (method definitions)
  ├─ line_calls()  identifiers followed by '(' per line; method chains (`std.json.encode`) kept,
  │                keywords and the current function name skipped
  ├─ scan_text()   tracks the current definition, collects (caller, callee) pairs
  ├─ build_graph() nodes = defined functions (sorted, deduped); edges only between defined functions,
  │                deduplicated
  └─ renderers     mermaid (graph TD), dot (digraph), json ({nodes, edges}), html (inline SVG + table)
```

## Limits and boundaries

- Heuristic line scanner, not a parser: a call split across lines (`foo(\n  x)`) or a call whose name is on the previous line is missed; method calls resolve only when the target is a top-level `fn` with the same dotted name; string literals and comments that look like calls may add phantom calls (they are dropped unless the target is also a defined function).
- Closures (`|x| -> u64 { helper(x) }`) attribute calls to the enclosing named function; nested functions and `impl` blocks are flattened by name.
- `html` layout is a single ring (no force layout); with hundreds of nodes labels overlap. `mermaid`/`dot` delegate layout to the viewer.
- No filtering (`--focus`, `--depth`) and no cycle highlighting.
- 5 unit tests (`blood test`) + `scripts/smoke.sh` (mermaid/dot/json/html over `agent-sidecar`, inline SVG validated with `xmllint`, single-file input, error paths).

## Provenance

Built for the Blood toolbox of this workspace: a zero-dependency graph view over our own Blood repositories (`agent-sidecar`, `bmuse`, `bharness`, `bscreen`, `bsvg`, `bweb`, `btadd`), so call structure is one command away.

## License

MIT — see [LICENSE](LICENSE).
