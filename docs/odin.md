[2026.08.30] 
Printing odin, use "core:log"

```odin
import "core:log"

@(test)
test_read_line :: proc(t: ^testing.T) {
	line := read_line("first\n", 0)
	log.info("line = %#v", line)
}
```
