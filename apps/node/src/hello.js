const os = require('os');
const v8 = require('v8');

// The /hello payload, pulled into its own module so step 19 can unit-test it
// without binding a port. Same runtime facts as before: nodeVersion tracks the
// base image, user changes when we drop root, maxHeapMb tracks the heap flag.
function helloPayload() {
  let user;
  try {
    user = os.userInfo().username;
  } catch {
    user = `uid ${process.getuid()}`; // no passwd entry (some minimal images)
  }
  return {
    message: 'Hello from the dockerization tutorial',
    nodeVersion: process.version,
    user,
    maxHeapMb: Math.round(v8.getHeapStatistics().heap_size_limit / 1024 / 1024),
  };
}

module.exports = { helloPayload };
