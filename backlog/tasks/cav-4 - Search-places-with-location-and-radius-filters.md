---
id: CAV-4
title: Search places with location and radius filters
status: Done
assignee: []
created_date: '2026-12-31T13:35:47Z'
updated_date: '2026-12-31T13:42:28Z'
field_updated_at:
  status: '2026-12-31T13:42:28.777Z'
  content: '2026-12-31T13:42:28.777Z'
labels: []
dependencies: []
priority: high
ordinal: 4000
workflow_history:
  - at: '2026-12-31T13:35:48Z'
    status: To Do
  - at: '2026-12-31T13:42:28Z'
    from: To Do
    status: Done
    checked: {ac: [1, 2, 3]}
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Search contact, house name, address, addendum, city, note text, and tags. Filter by place name or postcode and radius. Queries like Pizza in Amsterdam keep the city match.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 X House returns Contact X's place with address and addendum
- [x] #2 Pizza in Amsterdam returns Amsterdam pizza places
- [x] #3 Location accepts a place name or a postcode and radius limits results
<!-- AC:END -->
