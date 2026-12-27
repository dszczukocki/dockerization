const express = require('express');
const { helloPayload } = require('./hello');

const app = express();

// Deliberately reports runtime facts so every tutorial step has something
// observable: nodeVersion changes with the base image, user changes when we
// drop root, maxHeapMb changes with container-sized heap flags. The payload
// lives in ./hello so step 19 can unit-test it.
app.get('/hello', (req, res) => {
  res.json(helloPayload());
});

app.get('/health', (req, res) => {
  res.json({ status: 'UP' });
});

const server = app.listen(8080, () => {
  console.log('listening on 8080');
});

// Graceful shutdown: on SIGTERM, stop accepting connections and finish
// in-flight requests. Only works if node actually receives the signal —
// see step 07 (exec-form ENTRYPOINT).
process.on('SIGTERM', () => {
  console.log('SIGTERM received, closing server');
  server.close(() => process.exit(0));
});
