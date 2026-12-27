# Next steps — candidate lessons

- **A new app *shape*: static site + nginx** multi-stage (build assets, serve
  them). Teaches a Dockerfile that isn't a long-running JVM/Node process —
  different `HEALTHCHECK`, different signals.
- **Reproducible builds** (`SOURCE_DATE_EPOCH`, byte-identical digests on
  rebuild). Great lesson, but Maven/npm timestamps make it finicky to land.
