# A/B Tracking Schema

Add these columns to `execution_log` (Sheets) or `lead_executions` (Supabase):

| Column | Type | Filled by |
|---|---|---|
| `experiment_id` | text | Assign Reply Variant node |
| `variant` | text (A/B) | Assign Reply Variant node |
| `replied` | yes/no | Backfilled when a reply event matches the lead email |
| `replied_at` | timestamp | Reply event time |
| `booked` | yes/no | Backfilled by booking listener (email match) |
| `booked_at` | timestamp | Booking event time |

## Weekly report queries (Sheets formulas)

- Sends per variant: `=COUNTIFS(experiment_id_range, "reply-hook-v1", variant_range, "A")`
- Reply rate: `=COUNTIFS(variant_range,"A",replied_range,"yes") / sends_A`
- Booking rate: `=COUNTIFS(variant_range,"A",booked_range,"yes") / sends_A`
- Relative lift: `(booking_rate_B - booking_rate_A) / booking_rate_A`

## Supabase SQL

```sql
select variant,
       count(*) as sends,
       avg(case when replied then 1 else 0 end) as reply_rate,
       avg(case when booked then 1 else 0 end) as booking_rate
from lead_executions
where experiment_id = 'reply-hook-v1'
group by variant;
```

## Decision log (keep one row per experiment)

| Experiment | Ran | Sends A/B | Booking rate A/B | Decision | Promoted to |
|---|---|---|---|---|---|
| reply-hook-v1 | _(dates)_ | _/_ | _% / _% | _(winner / no difference)_ | _(prompt file updated)_ |
