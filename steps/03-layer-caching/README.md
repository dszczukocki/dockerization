# 03 — Layer ordering and the build cache

## What this is

Docker keeps the result of each instruction in a cache. It uses the cached
result again while the inputs of that instruction do not change. But when
one layer changes, Docker must build *all layers after it* again. The rule:
**put the instructions that change least at the top.** For a build tool,
this means: copy the dependency manifest first, download the dependencies,
then copy the code last.

## Try it

```bash
make 03                     # cold build: downloads dependencies, compiles
```

Now change only code — edit the message string in
`apps/java/src/main/java/demo/HelloController.java`, then:

```bash
make 03                     # rebuild
```

## What to observe

- The rebuild log shows `CACHED` for the `COPY pom.xml` and
  `mvn dependency:go-offline` layers. Only the compilation runs again. The
  last line of the `make` output shows the build time: **seconds, not
  minutes**, for the same code change that made step 01 build everything.
- For comparison, run `make 01`: there are no `CACHED` lines after the
  `COPY`, and Maven downloads all dependencies again.

## Why it matters in production

- This change costs nothing and makes each developer build and each CI
  build faster.
- The same rule makes *pulls* faster: image versions share layers that do
  not change, so nodes download only the changed layers (step 05 shows more).

Next: [04 — multi-stage builds](../04-multi-stage/README.md): remove the
compiler from the image that you ship.
