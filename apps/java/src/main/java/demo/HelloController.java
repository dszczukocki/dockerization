package demo;

import java.util.Map;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
class HelloController {

    /**
     * Deliberately reports runtime facts so every tutorial step has something
     * observable: the Java version changes with the base image, user changes
     * when we drop root, maxHeapMb changes with container-aware JVM flags.
     */
    @GetMapping("/hello")
    Map<String, Object> hello() {
        return Map.of(
                "message", "Hello from the dockerization tutorial",
                "javaVersion", System.getProperty("java.version"),
                "user", System.getProperty("user.name"),
                "maxHeapMb", Runtime.getRuntime().maxMemory() / (1024 * 1024));
    }
}
