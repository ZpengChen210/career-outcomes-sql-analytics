# Executive Summary — Synthetic Demonstration

**Scope:** All records and figures in this demonstration are fictional and generated independently of the original course dataset. The results show how the workflow operates, not real student or employer outcomes.

## Key results

- The demonstration includes 120 students, 6 companies and 180 offers. 101 offers are accepted (56.11%); 86 students have recorded offers (71.67%).
- The offer acceptance rates for standard, competitive and premium salary bands are 37.10%, 60.81% and 75.00%. The generator intentionally varies acceptance probabilities by salary band; these results are not empirical evidence of a causal salary effect.
- The survey pipeline reduces 37 raw rows to 32 clean records and retains 30 unique-name matches (93.75% of clean records). One unmatched and one ambiguous name are excluded.
- The complete-case compensation estimate is $209,090.91 (99 offers); assuming zero equity for missing values gives $195,027.78 (180 offers). The difference illustrates sensitivity to denominators and assumptions.
- The data-quality audit detects one intentionally unmatched student reference, and distinguishes 179 joined offer rows from 86 unique matched students.

## Implications for a real workflow

Monitor recruitment volume and acceptance separately, define student-level coverage explicitly, investigate unmatched references, and report missing-equity assumptions. A unique name match is not proof of identity; a reliable identifier would improve matching. These recommendations describe the analytical workflow, not evidence about any actual career management team.
