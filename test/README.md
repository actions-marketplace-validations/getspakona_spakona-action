Self-test fixture. `.github/workflows/test.yml` copies `broken.ts` or `fixed.ts` to `fixture/src/billing.ts`,
saves a baseline from Stripe's 2025-02-24.acacia OpenAPI document (stripe/openapi tag v1610), and checks it
against 2025-03-31.basil (tag v1620). Basil removed `current_period_end` from the subscription object, so
`broken.ts` must fail and `fixed.ts`, which reads it from the subscription's items, must pass.
