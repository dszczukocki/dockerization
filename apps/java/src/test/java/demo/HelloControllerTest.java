package demo;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.Map;
import org.junit.jupiter.api.Test;

// A plain unit test — no Spring context, so it runs in well under a second.
// Step 19 runs it inside a build stage: if this goes red, the image never
// gets built. The test is the gate.
class HelloControllerTest {

    @Test
    void reportsTheGreeting() {
        Map<String, Object> body = new HelloController().hello();
        assertEquals("Hello from the dockerization tutorial", body.get("message"));
    }

    @Test
    void reportsRuntimeFacts() {
        Map<String, Object> body = new HelloController().hello();
        assertTrue(body.containsKey("javaVersion"), "should report the java version");
        assertTrue(body.containsKey("user"), "should report the run-as user");
        assertTrue(body.containsKey("maxHeapMb"), "should report the heap ceiling");
    }
}
