# Testing Patterns

Quick reference for agents writing or reviewing tests.

## Test Level Selection
- Pure logic, no I/O → Unit test
- Crosses a boundary (DB, API, filesystem) → Integration test
- Critical user flow end-to-end → E2E test

## Coverage per Function/Model
Every function, endpoint, or model should cover:
- **Happy path**: valid inputs, expected output
- **Empty input**: null, undefined, empty collections, empty strings
- **Boundary values**: min, max, zero, negative, off-by-one
- **Error paths**: invalid input, network failures, timeouts, missing permissions
- **Concurrency** (when relevant): rapid calls, out-of-order responses, race conditions

## Core Rules
1. Test observable behavior, not implementation details
2. Each test verifies one specific concept
3. Tests are independent — no shared mutable state between tests
4. Mock at system boundaries only (databases, APIs, external services)
5. Test names read as specifications: `it('returns 404 when user not found')`
6. Tests must be capable of failing — verify they test real behavior
7. Avoid snapshot testing unless all changes are reviewed

## Test Structure
```
Arrange → Act → Assert
```
- **Arrange**: set up inputs, mocks, state
- **Act**: call the function or endpoint
- **Assert**: verify the output or side effect

## Data-Specific Testing
- Every model: unique + not_null on primary key (non-negotiable)
- Every source: freshness with warn_after and error_after
- Status/enum columns: accepted_values
- Boolean columns: accepted_values [true, false]
- Amount columns: range test (>= 0)
- Incremental models: test that incremental and full-refresh produce same result
- Models with complex joins: row count stability test

## Anti-Patterns
- Testing implementation details (private methods, internal state)
- Tests that always pass (testing non-nullable columns for null)
- Overly broad assertions (`expect(result).toBeTruthy()`)
- Tests coupled to each other (test B fails when test A is skipped)
- Mocking everything (tests pass but production breaks)
- DISTINCT as test fix for upstream duplication
- Snapshot tests as a substitute for specific assertions
