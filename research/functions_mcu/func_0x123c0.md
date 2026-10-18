# func_0x123c0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800123c0) | `0x000123c0` |
| code size | 10 B |
| region | code D (0x11894 tbb machine, 0x11cb4 OTA-init) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000dd8 — RAM (r0)

## Calls (callees)

- `func_0x0b854` (0x0000b854, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  123c0:  push {r4, lr}                     
  123c2:  ldr r0, [pc, #8]                  -> RAM
  123c4:  bl #0xb854                        -> func_0x0b854
  123c8:  pop {r4, pc}                      
  ; --- literal pool @0x123cc (1 words) - OUTSIDE function bounds ---
  123cc:  .word 0x20000dd8  ; RAM
```
