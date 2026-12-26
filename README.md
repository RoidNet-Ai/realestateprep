# realestateprep

House Tour: Real Estate Exam: original practice for US real estate license
exams, studied room by room like a house tour (see docs/identity.md).
Neutral branding, not affiliated with or endorsed by any state licensing
authority, state commission, or exam vendor. All questions are original
practice questions, not official exam questions; state law varies.
English only (owner exception 2026-12-17, docs/identity.md):
the license exam itself is in English.

## Content

- 588 original questions in 7 sections (83-86 each): Ownership & Rights,
  Contracts & Agency, Fair Housing & Law, Valuation & Finance, Real Estate
  Math, RESPA & Settlement, Title & Land Description. 4 choices, worked explanation and a citable public source on every
  question; every new explanation also says why each wrong choice
  is wrong. Tap an answer in practice and the result, correct
  answer and explanation appear at once.

- Added in the 84->124 pass: facts from CFPB Mortgages key terms, EPA lead-paint disclosure rule, DOJ Fair Housing Act and Black's Law Dictionary 2nd Ed. (thelawdictionary.org), each cited per item. Answer-length check: the correct answer is the unique longest option in 120 of 588 questions (20.4%), under the 40% test cap.

- The RESPA & Settlement section cites 12 CFR 1024.14 (ecfr.gov, fetched
  2026-12-01): no referral fees, no split charges except for actual
  services, unearned fees, the broad 'thing of value' definition,
  agreements by course of conduct, required use as a referral, permitted
  cooperative-brokerage splits, promotional/educational and employer
  payments, high prices not alone proof, and actual/necessary/distinct
  multiple services.
- The Title & Land Description section cites the BLM Oregon/Washington
  legal-descriptions page (or.blm.gov, fetched 2026-12-01) for the
  rectangular survey (townships of 36 square miles, 36 sections of 640
  acres, numbering from the northeast corner, smallest-piece-first
  descriptions, the Willamette Meridian) and Bouvier's / The Law
  Dictionary (public domain) for chain of title, marketable title, and
  adverse possession.
- Sources: HUD and DOJ fair housing pages, EPA lead-paint disclosure, CFPB
  mortgage key terms and LTV/DTI/points explainers, Bouvier's public-domain
  law dictionary for definitional property and contract law. Math items are
  worked examples computed from the stated formula.
- Study cheat sheet: ownership/law terms, finance terms, math formulas.

## Bank changes

Anything that touches `assets/questions` runs `tool/check_bank.sh` before
pushing. It is the longest-answer guard: one Flutter test, exit non-zero on a
padded key or a bank-wide drift, and it prints the measured rate, the item
count and the per-file counts either way.

## Features

Practice with instant feedback, timed exam mode, custom full test, missed-
questions review, readiness stats, daily streak, offline search. Fastlane
metadata en-US only + iOS text, AdMob and RevenueCat placeholders
(pro_weekly / pro_monthly / pro_yearly / pro_lifetime).

Disclaimer in-app: state law varies; not legal or financial advice.
Bank is 588 questions (doubled from 294 on 2026-12-17); rivals carry 600-1,500+, so growth stays queued.

## Monetization and status (2026-12-17, v1.3.0+5)

- Free: 35% of every section, capped at 100 (211 of 588 open), lock and
  free counts shown, fail-closed, paywall once after onboarding,
  closing it shows the discount offer, closing that goes home.
  Rewarded video opens +10 questions in a section.
- Products: pro_weekly $3.99, pro_monthly $8.99, pro_yearly $34.99,
  pro_yearly_discount $24.99, pro_lifetime $49.99,
  pro_lifetime_discount $39.99. RevenueCat project proje4979ff6 with
  both apps, 12 products, entitlement pro, offerings default + welcome.
  No Play or App Store app exists yet, so store products cannot be
  created until the apps are created in the consoles; public SDK keys
  still need to be added as repo secrets RC_ANDROID_KEY / RC_IOS_KEY.
- Ads: all 5 formats wired. AdMob app does not exist yet and API
  create returned 403 on 2026-12-17; real ids were pinned 2026-12-18. See docs/admob-blocker-history.md.
- Competitor study: docs/competitor-study.md. Review notes:
  docs/store/app-review-notes.txt. Not submitted to any store.
