const { test } = require('node:test');
const assert = require('node:assert');
const { helloPayload } = require('../src/hello');

// Runs under node's built-in test runner (`node --test`) — no dependency to
// install. Step 19 runs it inside a build stage: red here means no image.
test('reports the greeting', () => {
  assert.strictEqual(helloPayload().message, 'Hello from the dockerization tutorial');
});

test('reports runtime facts', () => {
  const body = helloPayload();
  assert.ok(body.nodeVersion, 'should report the node version');
  assert.ok(body.user, 'should report the run-as user');
  assert.ok(Number.isInteger(body.maxHeapMb), 'should report the heap ceiling');
});
