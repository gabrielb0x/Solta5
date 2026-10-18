# func_0x0cc08

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000cc08) | `0x0000cc08` |
| code size | 14 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x4000280c - peripheral (r0)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x0cd0c` (bl @0x0000cd5c)


## Disassembly

```asm
  0cc08:  ldr r0, [pc, #0xc]                -> peripheral
  0cc0a:  ldr r0, [r0]                      
  0cc0c:  bic r0, r0, #0x80                 
  0cc10:  ldr r1, [pc, #4]                  -> peripheral
  0cc12:  str r0, [r1]                      
  0cc14:  bx lr                             
  ; --- literal pool @0x0cc18 (1 words) - OUTSIDE function bounds ---
  0cc18:  .word 0x4000280c  ; peripheral
```
