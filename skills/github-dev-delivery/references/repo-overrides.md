# Repository-Specific Delivery Overrides

Consult this file during Stage 1 and Stage 2 of `github-dev-delivery` when the resolved repository matches an entry below. Prefer documenting stable build/test commands in each repository's own `AGENTS.md`; keep only delivery-specific caveats, fork redirects, or test exclusions here.

## `enmotech/swissql-core`

- **Acceptable remotes**: `enmotech/swissql-core` (canonical target) and `kamusis/swissql-core` (authorized fork push remote targeting upstream `enmotech/swissql-core`).
- **Default Mopheus workspace**: `dev-space` (project `swissql-core`).
- **Module-aware verification**:
  - **CLI (Go) changes only** (`swissql-cli/**`):
    ```bash
    cd swissql-cli && go test -count=1 ./...
    ```
    Isolate a single test with `go test -v -run "^<TestFuncName>$" <package_path>`.
  - **Backend (Java / Maven) changes only** (`swissql-backend/**`):
    ```bash
    mvn -f swissql-backend/pom.xml test -Dtest=!JdbcDriverAutoLoaderTest
    ```
    Require `BUILD SUCCESS`, 0 failures, 0 errors. Isolate a single test with `mvn -f swissql-backend/pom.xml test -Dtest=<TestClassName>#<methodName>`.
  - **Documentation only** (`docs/**`, `*.md`):
    Verify markdown syntax and links; skip Maven/Go compilation.
  - **Dual-stack / cross-cutting changes** (both `swissql-cli/` and `swissql-backend/`, or root build configs/scripts):
    Run both Go and Maven test suites above.
