# Security Checklist

Quick reference for agents reviewing security. Use alongside the `security-reviewer` agent.

## Pre-Commit
- No secrets in code (grep for password, secret, api_key, token)
- `.gitignore` covers: `.env`, `.env.local`, `*.pem`, `*.key`, `credentials.json`
- `.env.example` contains placeholders only, never real values

## Authentication
- Passwords: bcrypt (12+ rounds), scrypt, or argon2. Never MD5/SHA-1/plaintext
- Sessions: httpOnly + secure + sameSite cookies
- Session expiration set and enforced
- Login rate-limited (max 10 attempts per 15 minutes)
- Password reset tokens: time-limited (1 hour max), single-use
- MFA available for sensitive operations

## Authorization
- Every protected endpoint verifies authentication
- Resource access checks ownership (prevents IDOR)
- Admin endpoints verify admin role
- API keys scoped to minimum permissions
- JWTs validated: signature + expiration + issuer

## Input Validation
- All user input validated at system boundaries
- Allowlists preferred over denylists
- String lengths constrained (min/max)
- Numeric ranges validated
- File uploads: type + size + content verified
- SQL queries parameterized (no string concatenation)
- HTML output encoded (framework auto-escaping)
- URL redirects validated against allowlist

## Security Headers
```
Content-Security-Policy: default-src 'self'
Strict-Transport-Security: max-age=31536000; includeSubDomains
X-Content-Type-Options: nosniff
X-Frame-Options: DENY
Referrer-Policy: strict-origin-when-cross-origin
```

## CORS
- Exact origins specified, not wildcards
- Credentials enabled only for trusted origins
- Methods and headers restricted

## Data Protection
- Sensitive fields excluded from API responses and logs
- PII encrypted at rest where regulations require
- HTTPS for all external communication
- Database backups encrypted

## Error Handling
- Production errors return generic messages
- No stack traces, query details, or paths in responses

## OWASP Top 10 Quick Reference
1. Broken Access Control → auth on all endpoints, ownership checks
2. Cryptographic Failures → HTTPS, strong hashing, no secrets in code
3. Injection → parameterized queries, input validation
4. Insecure Design → threat modeling, specs before code
5. Security Misconfiguration → headers, minimal permissions, audit deps
6. Vulnerable Components → audit dependencies, regular updates
7. Auth Failures → strong passwords, rate limiting, session management
8. Data Integrity Failures → verify updates, signed artifacts
9. Logging Failures → log security events, never log secrets
10. SSRF → validate URLs, restrict outbound requests

## Data Pipeline Security
- No credentials in DAG files or dbt profiles in version control
- Connection strings via orchestrator secrets management
- PII handling: mask in logs, encrypt in exports, row-level security
- Production data never in dev/staging without anonymization
