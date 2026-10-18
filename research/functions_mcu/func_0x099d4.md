# func_0x099d4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800099d4) | `0x000099d4` |
| code size | 6 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40003000 - peripheral (r1)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x09a20` (bl @0x00009a34)


## Disassembly

```asm
  099d4:  ldr r1, [pc, #4]                  -> peripheral
  099d6:  str r0, [r1, #8]                  
  099d8:  bx lr                             
  ; --- literal pool @0x099dc (1 words) - OUTSIDE function bounds ---
  099dc:  .word 0x40003000  ; peripheral
```
