---
title: Build cache rollout
status: in progress
owner: platform
---

# Build cache rollout

Plain **Markdown** still renders with GitHub rules: tables, task lists, fenced code and footnotes[^1].

## Checklist

- [x] Measure the current build
- [x] Add the layer cache
- [ ] Turn off the old triggers

## Timings

| Step | Before | After |
|:-----|-------:|------:|
| Build | 377 s | 96 s |
| Deploy | 61 s | 58 s |

```yaml
concurrency:
  group: deploy-${{ github.ref_name }}
  cancel-in-progress: true
```

> A newer push cancels an older run, so the newest commit always deploys.

[^1]: Footnotes come from cmark-gfm.
