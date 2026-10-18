# func_0x09a00

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080009a00) | `0x00009a00` |
| code size | 6 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40003000 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x09a20` (bl @0x00009a2e)


## Disassembly

```asm
  09a00:  ldr r1, [pc, #4]                  -> peripheral
  09a02:  str r0, [r1, #4]                  
  09a04:  bx lr                             
  ; --- literal pool @0x09a08 (1 words) - OUTSIDE function bounds ---
  09a08:  .word 0x40003000  ; peripheral
```
