# func_0x0c6f0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000c6f0) | `0x0000c6f0` |
| code size | 6 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x42420000 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0c6f0:  ldr r1, [pc, #4]                  -> peripheral
  0c6f2:  str r0, [r1, #0x60]               
  0c6f4:  bx lr                             
  ; --- literal pool @0x0c6f8 (1 words) - OUTSIDE function bounds ---
  0c6f8:  .word 0x42420000  ; peripheral
```
