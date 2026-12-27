# github_rest_api

A Pony library for the GitHub REST API: typed models, HTTP request infrastructure, and Promise-based async results.

## Linting

Run `make lint` before considering any work done. Fix all issues it reports. `make lint` runs pony-lint (no `ssl=` needed). A clean lint run is part of "done" — don't open a PR or report completion with lint issues outstanding.

## Building and testing

```bash
make ssl=libressl                       # build + run unit tests + build examples
make unit-tests ssl=libressl            # unit tests only
make test-one t=TestName ssl=libressl   # run a single test by name
make integration-tests ssl=libressl     # tests against the real api.github.com (needs network; CI doesn't run them; set GITHUB_TOKEN to avoid the unauthenticated rate limit)
make examples ssl=libressl              # build examples only
make config=debug ssl=libressl          # debug build
make lint                               # run pony-lint (no ssl= needed)
make clean                              # clean build artifacts + corral deps
```

`ssl=` is required on every build and test target, set to your installed TLS library: `libressl`, `3.0.x`, or `1.1.x`. `make` runs `corral fetch` before compiling.

## Architecture

Operation primitives build URLs and pass work to short-lived actors in `request/`. Each actor owns one HTTP connection. Callers receive results through promises.

Keep HTTP infrastructure in `request/`. Do not import the parent package from it.

## Conventions

- Models are `class val` — immutable and shareable.
- Give each operation primitive a package-private `_apply_at(base_url, ...)` that its `apply` calls with the endpoint’s base URL (usually `"https://api.github.com"`), so unit tests can point it at `_MockHTTPListener`. Register an `operation-request-line/...` test for each one in `_OperationRequestLineTests`.
- An operation that has an object convenience method ships two examples — a plain one using the operation primitive and an `-oo` one using the method; an operation without a convenience method ships only the plain example.
