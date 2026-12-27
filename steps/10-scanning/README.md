# 10 — Vulnerability scanning

## What this is

All parts of your image — OS packages, the JVM, each dependency jar — can
have known vulnerabilities (CVEs). A scanner finds and lists them. Here,
Trivy scans the step 01 image and the final image, and you compare the
results. Trivy runs as a container; you install nothing on your computer.

## Try it

```bash
make final    # the scan target compares step 01 against the final image
make 10
```

Scan anything else the same way:

```bash
bash scripts/scan.sh dockerization/app:05-java-distroless
```

You can also compare with a hardened base image (Docker Hardened Images).
It has the same JRE version, but its publisher builds it again each time a
CVE fix is available, not on a fixed release schedule. It is free; no login
was necessary when we wrote this:

```bash
bash scripts/scan.sh dhi.io/eclipse-temurin:25-alpine
```

## What to observe

- **Total HIGH/CRITICAL: 47 (step 01) → 24 (final)** when we wrote this.
  The important part is *where* the difference comes from. Read the summary
  for each target, not only the total.
- The step 01 image contains the full `~/.m2` cache. Thus, Trivy scans your
  dependencies a second time, **plus all build plugins and duplicate library
  versions**. This gives **26** more findings, only because build files are
  in the image. The multi-stage build (step 04) keeps these files in the
  build stage, so they are not in the final image.
- The CVEs in your app's *own* dependencies are **the same in both images:
  21** in the app jar. A smaller image does not change your `pom.xml`. To fix
  these CVEs, update the dependency versions in `pom.xml`.
- The OS layer has few findings in both images: Ubuntu 24.04: **0**, alpine
  3.23.5: **3**. These numbers change when new CVEs are published. If you
  scan again tomorrow, the image is the same, but the report can be
  different. Scan on a schedule, not only when you build.
- The DHI scan above shows **0** HIGH/CRITICAL (`alpine 3.24`) when we wrote
  this, versus **3** for the usual alpine base. The publisher updates the
  base for you; with step 06's digest pin, you update it yourself with a
  pull request. This number also changes over time.

## Why it matters in production

- Each MB that you removed in steps 04–05 can also remove CVEs that you
  must examine. A smaller image is usually a more secure image.
- Registries and admission controllers can block images because of scan
  results. A smaller image passes this check more easily.
- With a hardened image catalog (for example, Docker Hardened Images), a
  team does not have to patch the base image itself.

Next: [11 — SBOM & provenance](../11-sbom-provenance/README.md): know what
is in the image without scanning it.
